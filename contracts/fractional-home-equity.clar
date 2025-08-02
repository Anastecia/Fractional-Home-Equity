;; fractional-home-equity.clar
;; This contract manages fractional ownership of a single real estate asset
;; and includes a shareholder voting system.

(define-constant CONTRACT_OWNER tx-sender)
(define-constant MANAGER (as-contract tx-sender))
(define-constant ONE_8_DECIMALS u100000000)

;; --- Errors
(define-constant ERR_NOT_AUTHORIZED u201)
(define-constant ERR_PROPERTY_NOT_INITIALIZED u202)
(define-constant ERR_SHARES_SOLD_OUT u203)
(define-constant ERR_INSUFFICIENT_PAYMENT u204)
(define-constant ERR_INSUFFICIENT_BALANCE u205)
(define-constant ERR_DIVIDENDS_NOT_AVAILABLE u206)
(define-constant ERR_PROPOSAL_NOT_FOUND u207)
(define-constant ERR_VOTING_CLOSED u208)
(define-constant ERR_ALREADY_VOTED u209)
(define-constant ERR_QUORUM_NOT_MET u210)
(define-constant ERR_PROPOSAL_ALREADY_EXECUTED u211)
(define-constant ERR_ZERO_SHARES u212)
(define-constant ERR_INVALID_VALUATION u213)
(define-constant ERR_INVALID_AMOUNT u214)
(define-constant ERR_EMPTY_DESCRIPTION u215)
(define-constant ERR_DIVISION_BY_ZERO u216)

;; --- Fungible Token for Shares
(define-fungible-token property-share-token)

;; --- Data Variables and Maps
(define-data-var property-initialized bool false)
(define-data-var total-valuation-stx uint u0)
(define-data-var total-shares uint u0)
(define-data-var share-price-per-stx uint u0) ;; price of 1 share in microSTX
(define-data-var total-dividends-deposited uint u0)
(define-data-var total-dividends-claimed uint u0)

(define-data-var next-proposal-id uint u0)
(define-map proposals uint {
    proposer: principal,
    description: (string-utf8 256),
    votes-for: uint,
    votes-against: uint,
    is-executed: bool
})

;; Fixed: Changed tuple syntax to use named fields
(define-map votes {proposal-id: uint, voter: principal} bool)

;; --- Initialization ---

;; @desc Initializes the property details. Can only be called once.
;; @param valuation: The total value of the property in microSTX.
;; @param shares: The total number of shares to issue.
(define-public (initialize-property (valuation uint) (shares uint))
    (let
        (
            (validated-valuation (if (and (> valuation u0) (>= valuation shares)) valuation u0))
            (validated-shares (if (> shares u0) shares u0))
            (calculated-price (if (and (> validated-valuation u0) (> validated-shares u0)) 
                                (/ validated-valuation validated-shares) u0))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) (err ERR_NOT_AUTHORIZED))
        (asserts! (not (var-get property-initialized)) (err ERR_PROPERTY_NOT_INITIALIZED))
        (asserts! (> validated-shares u0) (err ERR_ZERO_SHARES))
        (asserts! (> validated-valuation u0) (err ERR_INVALID_VALUATION))
        (asserts! (> calculated-price u0) (err ERR_INVALID_VALUATION))

        (var-set property-initialized true)
        (var-set total-valuation-stx validated-valuation)
        (var-set total-shares validated-shares)
        (var-set share-price-per-stx calculated-price)
        (try! (ft-mint? property-share-token validated-shares MANAGER))
        (ok true)
    )
)

;; --- Core Functions ---

;; @desc Allows users to buy property shares with STX.
;; @param num-shares: The number of shares to purchase.
(define-public (buy-shares (num-shares uint))
    (let
        (
            (price (* num-shares (var-get share-price-per-stx)))
            (sender tx-sender)
        )
        (asserts! (var-get property-initialized) (err ERR_PROPERTY_NOT_INITIALIZED))
        (asserts! (>= (ft-get-balance property-share-token MANAGER) num-shares) (err ERR_SHARES_SOLD_OUT))
        (asserts! (>= (stx-get-balance sender) price) (err ERR_INSUFFICIENT_PAYMENT))

        (try! (stx-transfer? price tx-sender MANAGER))
        (try! (as-contract (ft-transfer? property-share-token num-shares tx-sender sender)))

        (print {type: "buy-shares", buyer: sender, shares: num-shares, cost: price})
        (ok true)
    )
)

;; @desc Manager deposits rental income (dividends) into the contract.
;; @param amount: The amount of STX (in microSTX) to deposit.
(define-public (deposit-dividends (amount uint))
    (let
        (
            (validated-amount (if (> amount u0) amount u0))
            (new-total (+ (var-get total-dividends-deposited) validated-amount))
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) (err ERR_NOT_AUTHORIZED))
        (asserts! (> validated-amount u0) (err ERR_INVALID_AMOUNT))
        (try! (stx-transfer? validated-amount tx-sender MANAGER))
        (var-set total-dividends-deposited new-total)
        (print {type: "deposit-dividends", amount: validated-amount})
        (ok true)
    )
)

;; @desc Shareholders can claim their portion of the deposited dividends.
(define-public (claim-dividends)
    (let
        (
            (claimant tx-sender)
            (claimant-shares (ft-get-balance property-share-token claimant))
            (total-supply (ft-get-supply property-share-token))
            (available-dividends (- (var-get total-dividends-deposited) (var-get total-dividends-claimed)))
            (claimable-amount (/ (* claimant-shares available-dividends) total-supply))
        )
        (asserts! (> claimant-shares u0) (err ERR_INSUFFICIENT_BALANCE))
        (asserts! (> claimable-amount u0) (err ERR_DIVIDENDS_NOT_AVAILABLE))

        (try! (as-contract (stx-transfer? claimable-amount tx-sender claimant)))
        (var-set total-dividends-claimed (+ (var-get total-dividends-claimed) claimable-amount))

        (print {type: "claim-dividends", claimant: claimant, amount: claimable-amount})
        (ok true)
    )
)

;; --- Governance Functions ---

;; @desc Creates a new governance proposal.
;; @param description: A description of the proposal.
(define-public (create-proposal (description (string-utf8 256)))
    (let 
        (
            (proposer tx-sender)
            (validated-description (if (> (len description) u0) description u""))
            (proposal-id (var-get next-proposal-id))
        )
        (asserts! (> (ft-get-balance property-share-token proposer) u0) (err ERR_NOT_AUTHORIZED))
        (asserts! (> (len validated-description) u0) (err ERR_EMPTY_DESCRIPTION))
        (map-set proposals proposal-id {
            proposer: proposer,
            description: validated-description,
            votes-for: u0,
            votes-against: u0,
            is-executed: false
        })
        (var-set next-proposal-id (+ proposal-id u1))
        (ok proposal-id)
    )
)

;; @desc Cast a vote on a proposal.
;; @param proposal-id: The ID of the proposal to vote on.
;; @param in-favor: A boolean indicating the vote (true for 'for', false for 'against').
(define-public (vote (proposal-id uint) (in-favor bool))
    (let
        (
            (voter tx-sender)
            (proposal (unwrap! (map-get? proposals proposal-id) (err ERR_PROPOSAL_NOT_FOUND)))
            (vote-weight (ft-get-balance property-share-token voter))
            (vote-key {proposal-id: proposal-id, voter: voter})
        )
        (asserts! (not (get is-executed proposal)) (err ERR_VOTING_CLOSED))
        (asserts! (is-none (map-get? votes vote-key)) (err ERR_ALREADY_VOTED))
        (asserts! (> vote-weight u0) (err ERR_INSUFFICIENT_BALANCE))

        (map-set votes vote-key true)

        (if in-favor
            (map-set proposals proposal-id (merge proposal {votes-for: (+ (get votes-for proposal) vote-weight)}))
            (map-set proposals proposal-id (merge proposal {votes-against: (+ (get votes-against proposal) vote-weight)}))
        )
        (ok true)
    )
)

;; @desc Tally votes and mark proposal as executed (for now, doesn't trigger action).
;; @param proposal-id: The ID of the proposal to tally.
(define-public (tally-and-execute-proposal (proposal-id uint))
    (let
        (
            (proposal (unwrap! (map-get? proposals proposal-id) (err ERR_PROPOSAL_NOT_FOUND)))
            (total-votes (+ (get votes-for proposal) (get votes-against proposal)))
            (quorum (/ (ft-get-supply property-share-token) u2)) ;; 50% quorum
        )
        (asserts! (is-eq tx-sender CONTRACT_OWNER) (err ERR_NOT_AUTHORIZED))
        (asserts! (not (get is-executed proposal)) (err ERR_PROPOSAL_ALREADY_EXECUTED))
        (asserts! (>= total-votes quorum) (err ERR_QUORUM_NOT_MET))

        (map-set proposals proposal-id (merge proposal {is-executed: true}))

        (if (> (get votes-for proposal) (get votes-against proposal))
            (print {type: "proposal-passed", proposal-id: proposal-id})
            (print {type: "proposal-failed", proposal-id: proposal-id})
        )
        (ok true)
    )
)

;; --- Read-Only Functions ---
(define-read-only (get-property-info)
    (ok {
        initialized: (var-get property-initialized),
        total-valuation-stx: (var-get total-valuation-stx),
        total-shares: (var-get total-shares),
        share-price-per-stx: (var-get share-price-per-stx),
        shares-available: (ft-get-balance property-share-token MANAGER)
    })
)

(define-read-only (get-dividend-info)
    (ok {
        total-deposited: (var-get total-dividends-deposited),
        total-claimed: (var-get total-dividends-claimed),
        net-available: (- (var-get total-dividends-deposited) (var-get total-dividends-claimed))
    })
)

(define-read-only (get-proposal (proposal-id uint))
    (map-get? proposals proposal-id)
)

(define-read-only (get-my-balance (who principal))
    (ft-get-balance property-share-token who)
)

(define-read-only (get-vote-status (proposal-id uint) (voter principal))
    (map-get? votes {proposal-id: proposal-id, voter: voter})
)