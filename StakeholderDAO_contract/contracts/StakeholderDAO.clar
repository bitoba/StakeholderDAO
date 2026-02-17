;; title: StakeholderDAO
;; version: 1.0.0
;; summary: Investor governance infrastructure tokenizing shareholder rights
;; description: On-chain vote aggregation primitives for decentralized shareholder governance

;; traits
;;

;; token definitions
(define-fungible-token governance-token)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-stakeholder (err u101))
(define-constant err-proposal-not-found (err u102))
(define-constant err-proposal-expired (err u103))
(define-constant err-proposal-not-active (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-insufficient-tokens (err u106))
(define-constant err-invalid-parameters (err u107))
(define-constant err-proposal-already-executed (err u108))
(define-constant err-quorum-not-reached (err u109))

;; data vars
(define-data-var proposal-counter uint u0)
(define-data-var quorum-percentage uint u50) ;; 50% quorum requirement
(define-data-var total-supply uint u0)

;; data maps
(define-map stakeholders principal uint)

(define-map proposals
    uint
    {
        proposer: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        votes-for: uint,
        votes-against: uint,
        start-block: uint,
        end-block: uint,
        executed: bool,
        cancelled: bool
    }
)

(define-map votes
    {proposal-id: uint, voter: principal}
    {vote: bool, weight: uint}
)

;; private functions
(define-private (check-quorum (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) false))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (required-votes (/ (* (var-get total-supply) (var-get quorum-percentage)) u100))
        )
        (>= total-votes required-votes)
    )
)

(define-private (has-majority (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) false))
        )
        (> (get votes-for proposal) (get votes-against proposal))
    )
)

;; read only functions
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance governance-token account))
)

(define-read-only (get-total-supply)
    (ok (var-get total-supply))
)

(define-read-only (get-proposal (proposal-id uint))
    (ok (map-get? proposals proposal-id))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
    (ok (map-get? votes {proposal-id: proposal-id, voter: voter}))
)

(define-read-only (get-proposal-status (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (ok {
            passed: (and (check-quorum proposal-id) (has-majority proposal-id)),
            quorum-reached: (check-quorum proposal-id),
            votes-for: (get votes-for proposal),
            votes-against: (get votes-against proposal),
            executed: (get executed proposal),
            cancelled: (get cancelled proposal),
            active: (and
                (>= stacks-block-height (get start-block proposal))
                (<= stacks-block-height (get end-block proposal))
                (not (get executed proposal))
                (not (get cancelled proposal))
            )
        })
    )
)

(define-read-only (get-quorum-percentage)
    (ok (var-get quorum-percentage))
)

(define-read-only (is-stakeholder (account principal))
    (ok (is-some (map-get? stakeholders account)))
)

;; public functions

;; Mint governance tokens (owner only)
(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-parameters)
        (try! (ft-mint? governance-token amount recipient))
        (map-set stakeholders recipient (+ (default-to u0 (map-get? stakeholders recipient)) amount))
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)
    )
)

;; Transfer governance tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) err-owner-only)
        (asserts! (> amount u0) err-invalid-parameters)
        (try! (ft-transfer? governance-token amount sender recipient))

        ;; Update stakeholder balances
        (let
            (
                (sender-balance (default-to u0 (map-get? stakeholders sender)))
                (recipient-balance (default-to u0 (map-get? stakeholders recipient)))
            )
            (map-set stakeholders sender (- sender-balance amount))
            (map-set stakeholders recipient (+ recipient-balance amount))
        )
        (ok true)
    )
)

;; Create a new proposal
(define-public (create-proposal (title (string-ascii 100)) (description (string-ascii 500)) (duration uint))
    (let
        (
            (proposal-id (+ (var-get proposal-counter) u1))
            (token-balance (ft-get-balance governance-token tx-sender))
        )
        (asserts! (> token-balance u0) err-not-stakeholder)
        (asserts! (> duration u0) err-invalid-parameters)

        (map-set proposals proposal-id {
            proposer: tx-sender,
            title: title,
            description: description,
            votes-for: u0,
            votes-against: u0,
            start-block: stacks-block-height,
            end-block: (+ stacks-block-height duration),
            executed: false,
            cancelled: false
        })

        (var-set proposal-counter proposal-id)
        (ok proposal-id)
    )
)

;; Vote on a proposal
(define-public (vote (proposal-id uint) (vote-for bool))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
            (token-balance (ft-get-balance governance-token tx-sender))
            (existing-vote (map-get? votes {proposal-id: proposal-id, voter: tx-sender}))
        )
        (asserts! (> token-balance u0) err-insufficient-tokens)
        (asserts! (is-none existing-vote) err-already-voted)
        (asserts! (>= stacks-block-height (get start-block proposal)) err-proposal-not-active)
        (asserts! (<= stacks-block-height (get end-block proposal)) err-proposal-expired)
        (asserts! (not (get executed proposal)) err-proposal-already-executed)
        (asserts! (not (get cancelled proposal)) err-proposal-not-active)

        ;; Record the vote
        (map-set votes
            {proposal-id: proposal-id, voter: tx-sender}
            {vote: vote-for, weight: token-balance}
        )

        ;; Update proposal vote counts
        (map-set proposals proposal-id
            (merge proposal {
                votes-for: (if vote-for
                    (+ (get votes-for proposal) token-balance)
                    (get votes-for proposal)
                ),
                votes-against: (if vote-for
                    (get votes-against proposal)
                    (+ (get votes-against proposal) token-balance)
                )
            })
        )

        (ok true)
    )
)

;; Execute a proposal (if passed)
(define-public (execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (> stacks-block-height (get end-block proposal)) err-proposal-not-active)
        (asserts! (not (get executed proposal)) err-proposal-already-executed)
        (asserts! (not (get cancelled proposal)) err-proposal-not-active)
        (asserts! (check-quorum proposal-id) err-quorum-not-reached)
        (asserts! (has-majority proposal-id) err-quorum-not-reached)

        ;; Mark as executed
        (map-set proposals proposal-id
            (merge proposal {executed: true})
        )

        (ok true)
    )
)

;; Cancel a proposal (proposer or owner only)
(define-public (cancel-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) err-proposal-not-found))
        )
        (asserts! (or
            (is-eq tx-sender (get proposer proposal))
            (is-eq tx-sender contract-owner)
        ) err-owner-only)
        (asserts! (not (get executed proposal)) err-proposal-already-executed)
        (asserts! (not (get cancelled proposal)) err-proposal-not-active)

        ;; Mark as cancelled
        (map-set proposals proposal-id
            (merge proposal {cancelled: true})
        )

        (ok true)
    )
)

;; Update quorum percentage (owner only)
(define-public (set-quorum-percentage (new-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-percentage u100) err-invalid-parameters)
        (asserts! (> new-percentage u0) err-invalid-parameters)
        (var-set quorum-percentage new-percentage)
        (ok true)
    )
)
