;; title: ProteinAlt
;; version: 1.0.0
;; summary: Alternative protein and insect-based food industry exposure derivatives
;; description: A smart contract for trading derivatives tied to the alternative protein sector,
;;              including insect-based foods, plant-based proteins, and cultured meat products.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-position-closed (err u106))
(define-constant err-unauthorized (err u107))
(define-constant err-settlement-pending (err u108))

;; Derivative types
(define-constant derivative-type-insect-protein u1)
(define-constant derivative-type-plant-protein u2)
(define-constant derivative-type-cultured-meat u3)
(define-constant derivative-type-mixed-index u4)

;; data vars
;;
(define-data-var next-position-id uint u1)
(define-data-var contract-paused bool false)
(define-data-var total-positions-open uint u0)

;; Price oracles for different derivative types (in micro-units)
(define-data-var insect-protein-price uint u1000000) ;; $1.00 default
(define-data-var plant-protein-price uint u1200000) ;; $1.20 default
(define-data-var cultured-meat-price uint u5000000) ;; $5.00 default
(define-data-var mixed-index-price uint u2000000) ;; $2.00 default

;; data maps
;;

;; Store derivative positions
(define-map positions
    { position-id: uint }
    {
        owner: principal,
        derivative-type: uint,
        position-type: (string-ascii 10), ;; "long" or "short"
        entry-price: uint,
        amount: uint,
        collateral: uint,
        opened-at: uint,
        is-open: bool
    }
)

;; Track user's positions
(define-map user-positions
    { user: principal }
    { position-ids: (list 100 uint) }
)

;; Track user balances (collateral/margin)
(define-map user-balances
    { user: principal }
    { balance: uint }
)

;; Derivative metadata
(define-map derivative-info
    { derivative-type: uint }
    {
        name: (string-ascii 50),
        description: (string-ascii 200),
        is-active: bool
    }
)

;; public functions
;;

;; Initialize derivative types
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (map-set derivative-info
            { derivative-type: derivative-type-insect-protein }
            {
                name: "Insect Protein Index",
                description: "Derivative based on insect-based protein market performance",
                is-active: true
            }
        )
        (map-set derivative-info
            { derivative-type: derivative-type-plant-protein }
            {
                name: "Plant Protein Index",
                description: "Derivative based on plant-based protein market performance",
                is-active: true
            }
        )
        (map-set derivative-info
            { derivative-type: derivative-type-cultured-meat }
            {
                name: "Cultured Meat Index",
                description: "Derivative based on lab-grown meat market performance",
                is-active: true
            }
        )
        (map-set derivative-info
            { derivative-type: derivative-type-mixed-index }
            {
                name: "Alt-Protein Mixed Index",
                description: "Composite derivative covering all alternative protein sectors",
                is-active: true
            }
        )
        (ok true)
    )
)

;; Deposit collateral
(define-public (deposit-collateral (amount uint))
    (let
        (
            (current-balance (default-to u0 (get balance (map-get? user-balances { user: tx-sender }))))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (var-get contract-paused)) err-settlement-pending)
        (map-set user-balances
            { user: tx-sender }
            { balance: (+ current-balance amount) }
        )
        (ok amount)
    )
)

;; Withdraw collateral
(define-public (withdraw-collateral (amount uint))
    (let
        (
            (current-balance (default-to u0 (get balance (map-get? user-balances { user: tx-sender }))))
        )
        (asserts! (>= current-balance amount) err-insufficient-balance)
        (asserts! (> amount u0) err-invalid-amount)
        (map-set user-balances
            { user: tx-sender }
            { balance: (- current-balance amount) }
        )
        (ok amount)
    )
)

;; Open a derivative position
(define-public (open-position (derivative-type uint) (position-type (string-ascii 10)) (amount uint) (collateral uint))
    (let
        (
            (position-id (var-get next-position-id))
            (current-price (get-current-price derivative-type))
            (user-balance (default-to u0 (get balance (map-get? user-balances { user: tx-sender }))))
            (user-position-list (default-to (list) (get position-ids (map-get? user-positions { user: tx-sender }))))
        )
        (asserts! (not (var-get contract-paused)) err-settlement-pending)
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (> collateral u0) err-invalid-amount)
        (asserts! (>= user-balance collateral) err-insufficient-balance)
        (asserts! (is-some (map-get? derivative-info { derivative-type: derivative-type })) err-not-found)

        ;; Deduct collateral from user balance
        (map-set user-balances
            { user: tx-sender }
            { balance: (- user-balance collateral) }
        )

        ;; Create position
        (map-set positions
            { position-id: position-id }
            {
                owner: tx-sender,
                derivative-type: derivative-type,
                position-type: position-type,
                entry-price: current-price,
                amount: amount,
                collateral: collateral,
                opened-at: stacks-block-height,
                is-open: true
            }
        )

        ;; Update user positions list
        (map-set user-positions
            { user: tx-sender }
            { position-ids: (unwrap-panic (as-max-len? (append user-position-list position-id) u100)) }
        )

        ;; Increment counters
        (var-set next-position-id (+ position-id u1))
        (var-set total-positions-open (+ (var-get total-positions-open) u1))

        (ok position-id)
    )
)

;; Close a derivative position
(define-public (close-position (position-id uint))
    (let
        (
            (position (unwrap! (map-get? positions { position-id: position-id }) err-not-found))
            (current-price (get-current-price (get derivative-type position)))
            (entry-price (get entry-price position))
            (amount (get amount position))
            (collateral (get collateral position))
            (user-balance (default-to u0 (get balance (map-get? user-balances { user: tx-sender }))))
            (pnl (calculate-pnl (get position-type position) entry-price current-price amount))
            (final-balance (+ collateral pnl))
        )
        (asserts! (is-eq tx-sender (get owner position)) err-unauthorized)
        (asserts! (get is-open position) err-position-closed)

        ;; Mark position as closed
        (map-set positions
            { position-id: position-id }
            (merge position { is-open: false })
        )

        ;; Return collateral + PnL to user
        (map-set user-balances
            { user: tx-sender }
            { balance: (+ user-balance final-balance) }
        )

        ;; Decrement open positions
        (var-set total-positions-open (- (var-get total-positions-open) u1))

        (ok { pnl: pnl, final-balance: final-balance })
    )
)

;; Update price oracle (owner only)
(define-public (update-price (derivative-type uint) (new-price uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-price u0) err-invalid-price)

        (if (is-eq derivative-type derivative-type-insect-protein)
            (var-set insect-protein-price new-price)
            (if (is-eq derivative-type derivative-type-plant-protein)
                (var-set plant-protein-price new-price)
                (if (is-eq derivative-type derivative-type-cultured-meat)
                    (var-set cultured-meat-price new-price)
                    (if (is-eq derivative-type derivative-type-mixed-index)
                        (var-set mixed-index-price new-price)
                        false
                    )
                )
            )
        )
        (ok new-price)
    )
)

;; Toggle contract pause state (owner only)
(define-public (toggle-pause)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-paused (not (var-get contract-paused)))
        (ok (var-get contract-paused))
    )
)

;; read only functions
;;

;; Get current price for a derivative type
(define-read-only (get-current-price (derivative-type uint))
    (if (is-eq derivative-type derivative-type-insect-protein)
        (var-get insect-protein-price)
        (if (is-eq derivative-type derivative-type-plant-protein)
            (var-get plant-protein-price)
            (if (is-eq derivative-type derivative-type-cultured-meat)
                (var-get cultured-meat-price)
                (if (is-eq derivative-type derivative-type-mixed-index)
                    (var-get mixed-index-price)
                    u0
                )
            )
        )
    )
)

;; Get position details
(define-read-only (get-position (position-id uint))
    (map-get? positions { position-id: position-id })
)

;; Get user balance
(define-read-only (get-user-balance (user principal))
    (default-to u0 (get balance (map-get? user-balances { user: user })))
)

;; Get user positions
(define-read-only (get-user-positions (user principal))
    (default-to (list) (get position-ids (map-get? user-positions { user: user })))
)

;; Get derivative info
(define-read-only (get-derivative-info (derivative-type uint))
    (map-get? derivative-info { derivative-type: derivative-type })
)

;; Get contract stats
(define-read-only (get-contract-stats)
    {
        total-positions: (- (var-get next-position-id) u1),
        open-positions: (var-get total-positions-open),
        is-paused: (var-get contract-paused)
    }
)

;; Calculate position PnL
(define-read-only (get-position-pnl (position-id uint))
    (match (map-get? positions { position-id: position-id })
        position
        (let
            (
                (current-price (get-current-price (get derivative-type position)))
                (entry-price (get entry-price position))
                (amount (get amount position))
            )
            (ok (calculate-pnl (get position-type position) entry-price current-price amount))
        )
        err-not-found
    )
)

;; private functions
;;

;; Calculate profit/loss for a position
(define-private (calculate-pnl (position-type (string-ascii 10)) (entry-price uint) (exit-price uint) (amount uint))
    (let
        (
            (price-diff (if (> exit-price entry-price)
                (- exit-price entry-price)
                (- entry-price exit-price)
            ))
            (raw-pnl (/ (* price-diff amount) u1000000))
        )
        (if (is-eq position-type "long")
            (if (> exit-price entry-price)
                raw-pnl
                (if (> raw-pnl u0) (- u0 raw-pnl) u0)
            )
            (if (< exit-price entry-price)
                raw-pnl
                (if (> raw-pnl u0) (- u0 raw-pnl) u0)
            )
        )
    )
)
