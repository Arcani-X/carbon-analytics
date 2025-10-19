;; title: carbon-analytics
;; version: 1.0.0
;; summary: On-chain analytics and reporting for carbon offset portfolios
;; description: This contract provides comprehensive tracking, analytics, and reporting
;;              for carbon offset portfolios on the Stacks blockchain.

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-invalid-offset (err u105))

;; data vars
(define-data-var next-offset-id uint u1)
(define-data-var total-offsets-recorded uint u0)
(define-data-var total-carbon-offset uint u0)

;; data maps

;; Portfolio tracking: maps user principal to their portfolio stats
(define-map portfolios
    principal
    {
        total-offsets: uint,
        total-carbon: uint,
        last-updated: uint,
        is-active: bool
    }
)

;; Carbon offset records: detailed information about each offset
(define-map carbon-offsets
    uint ;; offset-id
    {
        owner: principal,
        carbon-amount: uint, ;; in tonnes CO2e (scaled by 1000 for decimals)
        offset-type: (string-ascii 50), ;; e.g., "renewable-energy", "reforestation"
        project-name: (string-ascii 100),
        vintage-year: uint,
        verification-standard: (string-ascii 50), ;; e.g., "VCS", "Gold Standard"
        timestamp: uint,
        retired: bool
    }
)

;; User offset index: maps user to list of their offset IDs
(define-map user-offset-ids
    principal
    (list 200 uint)
)

;; Analytics aggregation by offset type
(define-map type-analytics
    (string-ascii 50)
    {
        total-carbon: uint,
        count: uint
    }
)

;; Analytics aggregation by vintage year
(define-map vintage-analytics
    uint
    {
        total-carbon: uint,
        count: uint
    }
)

;; public functions

;; Initialize or activate a portfolio for a user
(define-public (create-portfolio)
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? portfolios caller)) err-already-exists)
        (ok (map-set portfolios caller {
            total-offsets: u0,
            total-carbon: u0,
            last-updated: stacks-block-height,
            is-active: true
        }))
    )
)

;; Record a new carbon offset
(define-public (record-offset
    (carbon-amount uint)
    (offset-type (string-ascii 50))
    (project-name (string-ascii 100))
    (vintage-year uint)
    (verification-standard (string-ascii 50)))
    (let
        (
            (caller tx-sender)
            (offset-id (var-get next-offset-id))
            (current-portfolio (unwrap! (map-get? portfolios caller) err-not-found))
            (current-offset-ids (default-to (list) (map-get? user-offset-ids caller)))
        )
        ;; Validate inputs
        (asserts! (> carbon-amount u0) err-invalid-amount)
        (asserts! (>= vintage-year u2000) err-invalid-offset)
        (asserts! (<= vintage-year u2100) err-invalid-offset)

        ;; Create the offset record
        (map-set carbon-offsets offset-id {
            owner: caller,
            carbon-amount: carbon-amount,
            offset-type: offset-type,
            project-name: project-name,
            vintage-year: vintage-year,
            verification-standard: verification-standard,
            timestamp: stacks-block-height,
            retired: false
        })

        ;; Update user's offset ID list
        (map-set user-offset-ids caller (unwrap-panic (as-max-len? (append current-offset-ids offset-id) u200)))

        ;; Update portfolio stats
        (map-set portfolios caller (merge current-portfolio {
            total-offsets: (+ (get total-offsets current-portfolio) u1),
            total-carbon: (+ (get total-carbon current-portfolio) carbon-amount),
            last-updated: stacks-block-height
        }))

        ;; Update global stats
        (var-set next-offset-id (+ offset-id u1))
        (var-set total-offsets-recorded (+ (var-get total-offsets-recorded) u1))
        (var-set total-carbon-offset (+ (var-get total-carbon-offset) carbon-amount))

        ;; Update type analytics
        (update-type-analytics offset-type carbon-amount)

        ;; Update vintage analytics
        (update-vintage-analytics vintage-year carbon-amount)

        (ok offset-id)
    )
)

;; Retire a carbon offset (mark as used)
(define-public (retire-offset (offset-id uint))
    (let
        (
            (offset-data (unwrap! (map-get? carbon-offsets offset-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get owner offset-data)) err-unauthorized)
        (asserts! (not (get retired offset-data)) err-invalid-offset)

        (ok (map-set carbon-offsets offset-id (merge offset-data { retired: true })))
    )
)

;; Update portfolio status
(define-public (toggle-portfolio-status (active bool))
    (let
        (
            (caller tx-sender)
            (current-portfolio (unwrap! (map-get? portfolios caller) err-not-found))
        )
        (ok (map-set portfolios caller (merge current-portfolio {
            is-active: active,
            last-updated: stacks-block-height
        })))
    )
)

;; read only functions

;; Get portfolio information for a user
(define-read-only (get-portfolio (user principal))
    (ok (map-get? portfolios user))
)

;; Get offset details by ID
(define-read-only (get-offset (offset-id uint))
    (ok (map-get? carbon-offsets offset-id))
)

;; Get all offset IDs for a user
(define-read-only (get-user-offsets (user principal))
    (ok (map-get? user-offset-ids user))
)

;; Get analytics by offset type
(define-read-only (get-type-analytics (offset-type (string-ascii 50)))
    (ok (map-get? type-analytics offset-type))
)

;; Get analytics by vintage year
(define-read-only (get-vintage-analytics (vintage-year uint))
    (ok (map-get? vintage-analytics vintage-year))
)

;; Get global statistics
(define-read-only (get-global-stats)
    (ok {
        total-offsets: (var-get total-offsets-recorded),
        total-carbon: (var-get total-carbon-offset),
        next-offset-id: (var-get next-offset-id)
    })
)

;; Calculate portfolio carbon intensity (average carbon per offset)
(define-read-only (get-portfolio-intensity (user principal))
    (let
        (
            (portfolio (unwrap! (map-get? portfolios user) err-not-found))
        )
        (if (> (get total-offsets portfolio) u0)
            (ok (/ (get total-carbon portfolio) (get total-offsets portfolio)))
            (ok u0)
        )
    )
)

;; Get portfolio retirement rate
(define-read-only (get-retirement-rate (user principal))
    (let
        (
            (offset-ids (default-to (list) (map-get? user-offset-ids user)))
        )
        (ok (calculate-retirement-rate offset-ids u0 u0))
    )
)

;; Check if portfolio exists and is active
(define-read-only (is-portfolio-active (user principal))
    (match (map-get? portfolios user)
        portfolio (ok (get is-active portfolio))
        (ok false)
    )
)

;; private functions

;; Update type analytics aggregation
(define-private (update-type-analytics (offset-type (string-ascii 50)) (carbon-amount uint))
    (let
        (
            (current-stats (default-to { total-carbon: u0, count: u0 } (map-get? type-analytics offset-type)))
        )
        (map-set type-analytics offset-type {
            total-carbon: (+ (get total-carbon current-stats) carbon-amount),
            count: (+ (get count current-stats) u1)
        })
    )
)

;; Update vintage analytics aggregation
(define-private (update-vintage-analytics (vintage-year uint) (carbon-amount uint))
    (let
        (
            (current-stats (default-to { total-carbon: u0, count: u0 } (map-get? vintage-analytics vintage-year)))
        )
        (map-set vintage-analytics vintage-year {
            total-carbon: (+ (get total-carbon current-stats) carbon-amount),
            count: (+ (get count current-stats) u1)
        })
    )
)

;; Calculate retirement rate for a list of offsets
(define-private (calculate-retirement-rate (offset-ids (list 200 uint)) (retired-count uint) (total-count uint))
    (let
        (
            (total (len offset-ids))
        )
        (if (is-eq total u0)
            u0
            (let
                (
                    (retired (fold count-retired-offsets offset-ids u0))
                )
                ;; Return percentage (scaled by 100)
                (/ (* retired u100) total)
            )
        )
    )
)

;; Count retired offsets (fold helper)
(define-private (count-retired-offsets (offset-id uint) (acc uint))
    (match (map-get? carbon-offsets offset-id)
        offset-data (if (get retired offset-data) (+ acc u1) acc)
        acc
    )
)
