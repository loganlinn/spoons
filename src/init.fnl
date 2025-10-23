;; EventIndicator.spoon - Visual menubar event indicator
;; A lightweight, fire-and-forget event notification system

(local socket-path (.. (os.getenv :TMPDIR) "hammerspoon-event-indicator.sock"))

(var obj {})
(set obj.__index obj)
(set obj.name "EventIndicator")
(set obj.version "1.0.0")
(set obj.author "Logan Linn")
(set obj.license "MIT")

;; Configuration
(set obj.default-duration 750) ; milliseconds
(set obj.frame-rate 60) ; fps for animations

;; State
(set obj.menubar nil)
(set obj.server nil)
(set obj.active-events {}) ; track active events by type
(set obj.flash-timers {}) ; track flash timers
(set obj.animation-timer nil)

;; Color palette - predefined event types
(local color-map
  {:bell {:red 1.0 :green 0.9 :blue 0.2 :alpha 1.0}     ; yellow
   :error {:red 1.0 :green 0.2 :blue 0.2 :alpha 1.0}    ; red
   :success {:red 0.2 :green 0.8 :blue 0.2 :alpha 1.0}  ; green
   :alert {:red 1.0 :green 0.6 :blue 0.0 :alpha 1.0}    ; orange
   :info {:red 0.3 :green 0.6 :blue 1.0 :alpha 1.0}     ; blue
   :default {:red 0.8 :green 0.8 :blue 0.8 :alpha 1.0}}) ; gray

;; Hash string to consistent color (for unknown event types)
(fn hash-to-color [s]
  (var h 0)
  (for [i 1 (length s)]
    (set h (+ (* h 31) (string.byte s i))))
  (let [hue (% (math.abs h) 360)
        sat 0.8
        val 0.9]
    ;; Simple HSV to RGB conversion
    (let [c (* val sat)
          x (* c (- 1 (math.abs (- (% (/ hue 60) 2) 1))))
          m (- val c)
          [r g b] (if (< hue 60) [c x 0]
                      (< hue 120) [x c 0]
                      (< hue 180) [0 c x]
                      (< hue 240) [0 x c]
                      (< hue 300) [x 0 c]
                      [c 0 x])]
      {:red (+ r m) :green (+ g m) :blue (+ b m) :alpha 1.0})))

;; Get color for event type
(fn obj.get-color [self event-type]
  (or (. color-map event-type)
      (hash-to-color event-type)))

;; Create canvas for indicator (simple filled circle)
(fn obj.create-canvas [self color]
  (let [size 16
        canvas (hs.canvas.new {:w size :h size :x 0 :y 0})]
    (canvas:appendElements
      [{:type :circle
        :action :fill
        :center {:x 0.5 :y 0.5}
        :radius 0.4
        :fillColor color}])
    canvas))

;; Update menubar display based on active events
(fn obj.update-display [self]
  (let [active-types (icollect [k v (pairs self.active-events)] k)]
    (if (> (length active-types) 0)
        ;; Show first active event (could mix colors in future)
        (let [event-type (. active-types 1)
              color (self:get-color event-type)
              canvas (self:create-canvas color)
              image (canvas:imageFromCanvas)]
          (self.menubar:setIcon image)
          (canvas:delete))
        ;; No active events - hide
        (self.menubar:setIcon nil))))

;; Flash event - show for duration then hide
(fn obj.flash [self event-type duration]
  ;; Cancel existing flash timer for this type
  (when (. self.flash-timers event-type)
    ((. self.flash-timers event-type):stop)
    (tset self.flash-timers event-type nil))

  ;; Activate event
  (tset self.active-events event-type true)
  (self:update-display)

  ;; Set timer to deactivate
  (let [timer (hs.timer.doAfter
                (/ duration 1000.0)
                (fn []
                  (tset self.active-events event-type nil)
                  (tset self.flash-timers event-type nil)
                  (self:update-display)))]
    (tset self.flash-timers event-type timer)))

;; Toggle event on
(fn obj.toggle-on [self event-type]
  (tset self.active-events event-type true)
  (self:update-display))

;; Toggle event off
(fn obj.toggle-off [self event-type]
  (tset self.active-events event-type nil)
  (self:update-display))

;; Parse message: "event_type[:duration|:on|:off]"
(fn obj.parse-message [self msg]
  (let [parts (icollect [p (msg:gmatch "[^:]+")] p)
        event-type (. parts 1)
        param (. parts 2)]
    (if (not param)
        {:type :flash :event event-type :duration self.default-duration}
        (= param :on)
        {:type :toggle-on :event event-type}
        (= param :off)
        {:type :toggle-off :event event-type}
        ;; Try to parse as duration
        (let [duration (tonumber param)]
          (if duration
              {:type :flash :event event-type :duration duration}
              {:type :flash :event event-type :duration self.default-duration})))))

;; Handle incoming message
(fn obj.handle-message [self msg]
  (let [parsed (self:parse-message msg)]
    (match parsed.type
      :flash (self:flash parsed.event parsed.duration)
      :toggle-on (self:toggle-on parsed.event)
      :toggle-off (self:toggle-off parsed.event))))

;; Start the server
(fn obj.start-server [self]
  ;; Remove old socket if exists
  (os.remove socket-path)

  ;; Create Unix domain socket server
  (let [server (hs.socket.new)]
    (server:setCallback
      (fn [sock data]
        (when data
          (let [msg (data:match "^%s*(.-)%s*$")] ; trim whitespace
            (when (> (length msg) 0)
              (self:handle-message msg))))))

    ;; Bind to Unix socket (datagram mode for fire-and-forget)
    (server:listen socket-path)
    (set self.server server)

    ;; Set permissions so anyone can write
    (os.execute (.. "chmod 666 " socket-path))

    (hs.printf "EventIndicator: listening on %s" socket-path)))

;; Stop the server
(fn obj.stop-server [self]
  (when self.server
    (self.server:disconnect)
    (set self.server nil))
  (os.remove socket-path))

;; Start the spoon
(fn obj.start [self]
  ;; Create menubar item (initially hidden)
  (set self.menubar (hs.menubar.new false))

  ;; Start server
  (self:start-server)

  (hs.printf "EventIndicator started")
  self)

;; Stop the spoon
(fn obj.stop [self]
  ;; Stop all timers
  (each [_ timer (pairs self.flash-timers)]
    (timer:stop))
  (set self.flash-timers {})

  ;; Stop server
  (self:stop-server)

  ;; Remove menubar
  (when self.menubar
    (self.menubar:delete)
    (set self.menubar nil))

  (hs.printf "EventIndicator stopped")
  self)

obj
