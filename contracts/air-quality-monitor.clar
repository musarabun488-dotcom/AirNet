;; AirNet - Blockchain Air Quality Monitoring System
;; This contract manages a network of air quality monitoring stations
;; providing transparent and tamper-proof environmental data

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-unauthorized (err u101))
(define-constant err-invalid-station (err u102))
(define-constant err-station-exists (err u103))
(define-constant err-station-inactive (err u104))
(define-constant err-invalid-reading (err u105))
(define-constant err-station-not-found (err u106))
(define-constant err-invalid-parameters (err u107))

;; Air Quality Index categories
(define-constant aqi-good u50)
(define-constant aqi-moderate u100)
(define-constant aqi-unhealthy-sensitive u150)
(define-constant aqi-unhealthy u200)
(define-constant aqi-very-unhealthy u300)

;; Data Variables
(define-data-var next-station-id uint u1)
(define-data-var total-stations uint u0)
(define-data-var total-readings uint u0)

;; Data Maps

;; Station information storage
(define-map stations
  { station-id: uint }
  {
    name: (string-ascii 50),
    location: (string-ascii 100),
    operator: principal,
    active: bool,
    registered-at: uint,
    last-reading-at: uint
  }
)

;; Current air quality readings for each station
(define-map current-readings
  { station-id: uint }
  {
    pm25: uint,         ;; PM2.5 levels (ug/m3)
    pm10: uint,         ;; PM10 levels (ug/m3)
    no2: uint,          ;; Nitrogen dioxide (ppb)
    o3: uint,           ;; Ozone (ppb)
    co: uint,           ;; Carbon monoxide (ppm)
    so2: uint,          ;; Sulfur dioxide (ppb)
    aqi: uint,          ;; Calculated Air Quality Index
    quality-level: (string-ascii 20),  ;; Quality description
    timestamp: uint,
    reading-count: uint
  }
)

;; Historical readings storage (last 100 readings per station)
(define-map reading-history
  { station-id: uint, reading-index: uint }
  {
    pm25: uint,
    pm10: uint,
    no2: uint,
    o3: uint,
    co: uint,
    so2: uint,
    aqi: uint,
    quality-level: (string-ascii 20),
    timestamp: uint
  }
)

;; Station operator authorization
(define-map authorized-operators
  { operator: principal }
  { authorized: bool }
)

;; Daily statistics per station
(define-map daily-stats
  { station-id: uint, date: uint }
  {
    avg-aqi: uint,
    max-aqi: uint,
    min-aqi: uint,
    reading-count: uint
  }
)

;; Read-only functions

;; Get station information
(define-read-only (get-station-info (station-id uint))
  (map-get? stations { station-id: station-id })
)

;; Get current air quality reading for a station
(define-read-only (get-current-reading (station-id uint))
  (map-get? current-readings { station-id: station-id })
)

;; Get historical reading by index
(define-read-only (get-historical-reading (station-id uint) (reading-index uint))
  (map-get? reading-history { station-id: station-id, reading-index: reading-index })
)

;; Get daily statistics
(define-read-only (get-daily-stats (station-id uint) (date uint))
  (map-get? daily-stats { station-id: station-id, date: date })
)

;; Check if operator is authorized
(define-read-only (is-authorized-operator (operator principal))
  (default-to false (get authorized (map-get? authorized-operators { operator: operator })))
)

;; Get total number of stations
(define-read-only (get-total-stations)
  (var-get total-stations)
)

;; Get total number of readings across all stations
(define-read-only (get-total-readings)
  (var-get total-readings)
)

;; Calculate Air Quality Index from PM2.5 (simplified calculation)
(define-read-only (calculate-aqi (pm25 uint) (pm10 uint) (no2 uint) (o3 uint) (co uint) (so2 uint))
  (let
    (
      ;; Simple AQI calculation based on PM2.5 (primary pollutant)
      (pm25-aqi (if (<= pm25 u12) 
                    (/ (* pm25 u50) u12)
                    (if (<= pm25 u35)
                        (+ u50 (/ (* (- pm25 u12) u50) u23))
                        (if (<= pm25 u55)
                            (+ u100 (/ (* (- pm25 u35) u50) u20))
                            (if (<= pm25 u150)
                                (+ u150 (/ (* (- pm25 u55) u50) u95))
                                (if (<= pm25 u250)
                                    (+ u200 (/ (* (- pm25 u150) u100) u100))
                                    (+ u300 (/ (* (- pm25 u250) u200) u250))))))))
      ;; Additional factors for other pollutants (simplified)
      (pm10-factor (if (> pm10 u54) (/ (- pm10 u54) u10) u0))
      (no2-factor (if (> no2 u53) (/ (- no2 u53) u5) u0))
      (o3-factor (if (> o3 u54) (/ (- o3 u54) u5) u0))
      (co-factor (if (> co u4) (/ (- co u4) u2) u0))
      (so2-factor (if (> so2 u35) (/ (- so2 u35) u3) u0))
    )
    (+ pm25-aqi pm10-factor no2-factor o3-factor co-factor so2-factor)
  )
)

;; Get quality level description from AQI
(define-read-only (get-quality-level (aqi uint))
  (if (<= aqi aqi-good)
      "Good"
      (if (<= aqi aqi-moderate)
          "Moderate"
          (if (<= aqi aqi-unhealthy-sensitive)
              "Unhealthy-Sensitive"
              (if (<= aqi aqi-unhealthy)
                  "Unhealthy"
                  (if (<= aqi aqi-very-unhealthy)
                      "Very Unhealthy"
                      "Hazardous")))))
)

;; Validate reading parameters
(define-read-only (is-valid-reading (pm25 uint) (pm10 uint) (no2 uint) (o3 uint) (co uint) (so2 uint))
  (and 
    (<= pm25 u1000)    ;; Max 1000 ug/m3
    (<= pm10 u2000)    ;; Max 2000 ug/m3
    (<= no2 u500)      ;; Max 500 ppb
    (<= o3 u500)       ;; Max 500 ppb
    (<= co u100)       ;; Max 100 ppm
    (<= so2 u1000)     ;; Max 1000 ppb
  )
)

;; Public functions

;; Register a new monitoring station (owner only)
(define-public (register-station (name (string-ascii 50)) (location (string-ascii 100)) (operator principal))
  (let
    (
      (station-id (var-get next-station-id))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> (len name) u0) err-invalid-parameters)
    (asserts! (> (len location) u0) err-invalid-parameters)
    (asserts! (is-none (map-get? stations { station-id: station-id })) err-station-exists)
    
    ;; Create station record
    (map-set stations
      { station-id: station-id }
      {
        name: name,
        location: location,
        operator: operator,
        active: true,
        registered-at: burn-block-height,
        last-reading-at: u0
      }
    )
    
    ;; Authorize the operator
    (map-set authorized-operators
      { operator: operator }
      { authorized: true }
    )
    
    ;; Update counters
    (var-set next-station-id (+ station-id u1))
    (var-set total-stations (+ (var-get total-stations) u1))
    
    (ok station-id)
  )
)

;; Submit air quality reading (authorized operators only)
(define-public (submit-reading (station-id uint) (pm25 uint) (pm10 uint) (no2 uint) (o3 uint) (co uint) (so2 uint))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-station-not-found))
      (calculated-aqi (calculate-aqi pm25 pm10 no2 o3 co so2))
      (quality-level (get-quality-level calculated-aqi))
      (current-time burn-block-height)
      (current-reading (map-get? current-readings { station-id: station-id }))
      (reading-count (match current-reading some-reading (+ (get reading-count some-reading) u1) u1))
      (reading-index (mod (- reading-count u1) u100)) ;; Keep last 100 readings
    )
    ;; Validation checks
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-eq tx-sender (get operator station))
                  (is-authorized-operator tx-sender)) err-unauthorized)
    (asserts! (get active station) err-station-inactive)
    (asserts! (is-valid-reading pm25 pm10 no2 o3 co so2) err-invalid-reading)
    
    ;; Update current reading
    (map-set current-readings
      { station-id: station-id }
      {
        pm25: pm25,
        pm10: pm10,
        no2: no2,
        o3: o3,
        co: co,
        so2: so2,
        aqi: calculated-aqi,
        quality-level: quality-level,
        timestamp: current-time,
        reading-count: reading-count
      }
    )
    
    ;; Store in historical data
    (map-set reading-history
      { station-id: station-id, reading-index: reading-index }
      {
        pm25: pm25,
        pm10: pm10,
        no2: no2,
        o3: o3,
        co: co,
        so2: so2,
        aqi: calculated-aqi,
        quality-level: quality-level,
        timestamp: current-time
      }
    )
    
    ;; Update station last reading time
    (map-set stations
      { station-id: station-id }
      (merge station { last-reading-at: current-time })
    )
    
    ;; Update daily statistics
    (update-daily-stats station-id calculated-aqi current-time)
    
    ;; Update total readings counter
    (var-set total-readings (+ (var-get total-readings) u1))
    
    (ok {
      aqi: calculated-aqi,
      quality-level: quality-level,
      reading-count: reading-count
    })
  )
)

;; Update daily statistics (internal function)
(define-private (update-daily-stats (station-id uint) (aqi uint) (timestamp uint))
  (let
    (
      (date (/ timestamp u144)) ;; Approximate daily grouping
      (existing-stats (map-get? daily-stats { station-id: station-id, date: date }))
    )
    (match existing-stats
      some-stats
      (let
        (
          (count (+ (get reading-count some-stats) u1))
          (total-aqi (+ (* (get avg-aqi some-stats) (get reading-count some-stats)) aqi))
          (new-avg (/ total-aqi count))
          (new-max (if (> aqi (get max-aqi some-stats)) aqi (get max-aqi some-stats)))
          (new-min (if (< aqi (get min-aqi some-stats)) aqi (get min-aqi some-stats)))
        )
        (map-set daily-stats
          { station-id: station-id, date: date }
          {
            avg-aqi: new-avg,
            max-aqi: new-max,
            min-aqi: new-min,
            reading-count: count
          }
        )
      )
      ;; First reading for this day
      (map-set daily-stats
        { station-id: station-id, date: date }
        {
          avg-aqi: aqi,
          max-aqi: aqi,
          min-aqi: aqi,
          reading-count: u1
        }
      )
    )
  )
)

;; Activate/deactivate station (owner only)
(define-public (set-station-status (station-id uint) (active bool))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-station-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set stations
      { station-id: station-id }
      (merge station { active: active })
    )
    
    (ok true)
  )
)

;; Authorize/deauthorize operator (owner only)
(define-public (set-operator-authorization (operator principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set authorized-operators
      { operator: operator }
      { authorized: authorized }
    )
    
    (ok true)
  )
)

;; Transfer station ownership (current operator only)
(define-public (transfer-station (station-id uint) (new-operator principal))
  (let
    (
      (station (unwrap! (map-get? stations { station-id: station-id }) err-station-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) 
                  (is-eq tx-sender (get operator station))) err-unauthorized)
    
    ;; Update station operator
    (map-set stations
      { station-id: station-id }
      (merge station { operator: new-operator })
    )
    
    ;; Authorize new operator
    (map-set authorized-operators
      { operator: new-operator }
      { authorized: true }
    )
    
    (ok true)
  )
)

;; title: air-quality-monitor
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

