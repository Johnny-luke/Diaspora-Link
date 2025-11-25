;; DiasporaLink - Emigrants delegate credit to family members
;; A simple contract for credit delegation on Stacks blockchain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-credit (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-not-found (err u105))

;; Data Variables
(define-data-var contract-active bool true)

;; Data Maps
;; Store credit delegations: emigrant -> family-member -> credit-limit
(define-map delegations
    {emigrant: principal, family-member: principal}
    {
        credit-limit: uint,
        used-credit: uint,
        active: bool
    }
)

;; Store emigrant's total allocated credit
(define-map emigrant-totals
    principal
    {total-allocated: uint}
)

;; Read-only functions

;; Get delegation details
(define-read-only (get-delegation (emigrant principal) (family-member principal))
    (map-get? delegations {emigrant: emigrant, family-member: family-member})
)

;; Get available credit for a family member
(define-read-only (get-available-credit (emigrant principal) (family-member principal))
    (match (map-get? delegations {emigrant: emigrant, family-member: family-member})
        delegation
        (if (get active delegation)
            (ok (- (get credit-limit delegation) (get used-credit delegation)))
            (ok u0)
        )
        (ok u0)
    )
)

;; Get emigrant's total allocated credit
(define-read-only (get-emigrant-total (emigrant principal))
    (default-to {total-allocated: u0}
        (map-get? emigrant-totals emigrant)
    )
)

;; Check if contract is active
(define-read-only (is-contract-active)
    (ok (var-get contract-active))
)

;; Public functions

;; Create a new credit delegation
(define-public (create-delegation (family-member principal) (credit-limit uint))
    (let
        (
            (emigrant tx-sender)
            (existing (map-get? delegations {emigrant: emigrant, family-member: family-member}))
        )
        (asserts! (var-get contract-active) err-not-authorized)
        (asserts! (> credit-limit u0) err-invalid-amount)
        (asserts! (is-none existing) err-already-exists)
        (asserts! (not (is-eq emigrant family-member)) err-not-authorized)
        
        ;; Create the delegation
        (map-set delegations
            {emigrant: emigrant, family-member: family-member}
            {
                credit-limit: credit-limit,
                used-credit: u0,
                active: true
            }
        )
        
        ;; Update emigrant's total allocated credit
        (let
            (
                (current-total (get total-allocated (get-emigrant-total emigrant)))
                (new-total (+ current-total credit-limit))
            )
            (map-set emigrant-totals
                emigrant
                {total-allocated: new-total}
            )
        )
        
        (ok true)
    )
)

;; Use credit (called by family member)
(define-public (use-credit (emigrant principal) (amount uint))
    (let
        (
            (family-member tx-sender)
            (delegation (unwrap! (map-get? delegations {emigrant: emigrant, family-member: family-member}) err-not-found))
        )
        (asserts! (var-get contract-active) err-not-authorized)
        (asserts! (get active delegation) err-not-authorized)
        (asserts! (> amount u0) err-invalid-amount)
        
        (let
            (
                (available (- (get credit-limit delegation) (get used-credit delegation)))
            )
            (asserts! (>= available amount) err-insufficient-credit)
            
            ;; Update used credit
            (map-set delegations
                {emigrant: emigrant, family-member: family-member}
                {
                    credit-limit: (get credit-limit delegation),
                    used-credit: (+ (get used-credit delegation) amount),
                    active: (get active delegation)
                }
            )
            
            (ok amount)
        )
    )
)

;; Increase credit limit
(define-public (increase-credit-limit (family-member principal) (additional-credit uint))
    (let
        (
            (emigrant tx-sender)
            (delegation (unwrap! (map-get? delegations {emigrant: emigrant, family-member: family-member}) err-not-found))
        )
        (asserts! (var-get contract-active) err-not-authorized)
        (asserts! (> additional-credit u0) err-invalid-amount)
        
        (let
            (
                (new-limit (+ (get credit-limit delegation) additional-credit))
            )
            ;; Update delegation
            (map-set delegations
                {emigrant: emigrant, family-member: family-member}
                {
                    credit-limit: new-limit,
                    used-credit: (get used-credit delegation),
                    active: (get active delegation)
                }
            )
            
            ;; Update emigrant's total
            (let
                (
                    (current-total (get total-allocated (get-emigrant-total emigrant)))
                    (new-total (+ current-total additional-credit))
                )
                (map-set emigrant-totals
                    emigrant
                    {total-allocated: new-total}
                )
            )
            
            (ok new-limit)
        )
    )
)

;; Deactivate delegation
(define-public (deactivate-delegation (family-member principal))
    (let
        (
            (emigrant tx-sender)
            (delegation (unwrap! (map-get? delegations {emigrant: emigrant, family-member: family-member}) err-not-found))
        )
        (map-set delegations
            {emigrant: emigrant, family-member: family-member}
            {
                credit-limit: (get credit-limit delegation),
                used-credit: (get used-credit delegation),
                active: false
            }
        )
        (ok true)
    )
)

;; Reactivate delegation
(define-public (reactivate-delegation (family-member principal))
    (let
        (
            (emigrant tx-sender)
            (delegation (unwrap! (map-get? delegations {emigrant: emigrant, family-member: family-member}) err-not-found))
        )
        (map-set delegations
            {emigrant: emigrant, family-member: family-member}
            {
                credit-limit: (get credit-limit delegation),
                used-credit: (get used-credit delegation),
                active: true
            }
        )
        (ok true)
    )
)

;; Reset used credit (emigrant can reset to allow more usage)
(define-public (reset-used-credit (family-member principal))
    (let
        (
            (emigrant tx-sender)
            (delegation (unwrap! (map-get? delegations {emigrant: emigrant, family-member: family-member}) err-not-found))
        )
        (map-set delegations
            {emigrant: emigrant, family-member: family-member}
            {
                credit-limit: (get credit-limit delegation),
                used-credit: u0,
                active: (get active delegation)
            }
        )
        (ok true)
    )
)

;; Admin function to toggle contract active state
(define-public (toggle-contract-active)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set contract-active (not (var-get contract-active)))
        (ok (var-get contract-active))
    )
)