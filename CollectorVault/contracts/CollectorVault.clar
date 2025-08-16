;; CollectorVault Decentralized Digital Collectibles Marketplace
;; A Stacks-based platform for trading digital collectibles, building collections, and earning collector rewards

;; Constants
(define-constant marketplace-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-stock (err u103))
(define-constant err-invalid-params (err u104))
(define-constant err-not-authorized (err u105))

;; Data Variables
(define-data-var next-collection-id uint u1)
(define-data-var next-item-id uint u1)
(define-data-var marketplace-fee uint u250) ;; 2.5% in basis points

;; Data Maps
(define-map collections 
    uint 
    {
        name: (string-ascii 50),
        curator: principal,
        is-live: bool,
        total-collectors: uint,
        created-at: uint
    }
)

(define-map collector-profiles 
    principal 
    {
        username: (string-ascii 30),
        reputation-score: uint,
        collections-joined: uint,
        items-owned: uint,
        achievements-unlocked: uint,
        joined-at: uint
    }
)

(define-map collectible-items 
    uint 
    {
        collection-id: uint,
        item-title: (string-ascii 50),
        rarity-level: (string-ascii 20),
        price: uint,
        total-supply: uint,
        minted-count: uint,
        is-active: bool
    }
)

(define-map collector-holdings 
    {collector: principal, item-id: uint} 
    {
        quantity: uint,
        acquired-at: uint
    }
)

(define-map collection-rankings 
    {collector: principal, collection-id: uint} 
    {
        highest-value: uint,
        last-activity: uint,
        items-collected: uint
    }
)

(define-map achievement-rewards 
    uint 
    {
        reward-title: (string-ascii 50),
        description: (string-ascii 100),
        stx-reward: uint,
        is-available: bool
    }
)

(define-map collector-achievements 
    {collector: principal, achievement-id: uint} 
    bool
)

;; Public Functions

;; Create a new collection on the marketplace
(define-public (launch-collection (name (string-ascii 50)))
    (let 
        ((collection-id (var-get next-collection-id)))
        (asserts! (is-eq tx-sender marketplace-owner) err-owner-only)
        (map-set collections collection-id {
            name: name,
            curator: tx-sender,
            is-live: true,
            total-collectors: u0,
            created-at: stacks-block-height
        })
        (var-set next-collection-id (+ collection-id u1))
        (ok collection-id)
    )
)

;; Register as a collector
(define-public (register-collector (username (string-ascii 30)))
    (let 
        ((existing-profile (map-get? collector-profiles tx-sender)))
        (asserts! (is-none existing-profile) err-already-exists)
        (map-set collector-profiles tx-sender {
            username: username,
            reputation-score: u0,
            collections-joined: u0,
            items-owned: u0,
            achievements-unlocked: u0,
            joined-at: stacks-block-height
        })
        (ok true)
    )
)

;; Log collector activity and update rankings
(define-public (log-activity (collection-id uint) (activity-value uint))
    (let 
        ((collection (unwrap! (map-get? collections collection-id) err-not-found))
         (current-ranking (default-to 
            {highest-value: u0, last-activity: u0, items-collected: u0} 
            (map-get? collection-rankings {collector: tx-sender, collection-id: collection-id})))
         (collector-profile (unwrap! (map-get? collector-profiles tx-sender) err-not-found)))
        
        (asserts! (get is-live collection) err-not-found)
        
        ;; Update rankings if new high value
        (if (> activity-value (get highest-value current-ranking))
            (begin
                (map-set collection-rankings 
                    {collector: tx-sender, collection-id: collection-id}
                    {
                        highest-value: activity-value,
                        last-activity: stacks-block-height,
                        items-collected: (+ (get items-collected current-ranking) u1)
                    }
                )
                ;; Update collector profile stats
                (map-set collector-profiles tx-sender
                    (merge collector-profile {
                        reputation-score: (+ (get reputation-score collector-profile) activity-value),
                        collections-joined: (if (is-eq (get items-collected current-ranking) u0) 
                                            (+ (get collections-joined collector-profile) u1)
                                            (get collections-joined collector-profile))
                    })
                )
                (ok true)
            )
            (ok false)
        )
    )
)

;; Mint new collectible item
(define-public (mint-item (collection-id uint) (item-title (string-ascii 50)) (rarity-level (string-ascii 20)) (price uint) (total-supply uint))
    (let 
        ((item-id (var-get next-item-id))
         (collection (unwrap! (map-get? collections collection-id) err-not-found)))
        
        (asserts! (is-eq tx-sender (get curator collection)) err-not-authorized)
        (asserts! (> total-supply u0) err-invalid-params)
        
        (map-set collectible-items item-id {
            collection-id: collection-id,
            item-title: item-title,
            rarity-level: rarity-level,
            price: price,
            total-supply: total-supply,
            minted-count: u0,
            is-active: true
        })
        (var-set next-item-id (+ item-id u1))
        (ok item-id)
    )
)

;; Purchase collectible item
(define-public (purchase-item (item-id uint))
    (let 
        ((collectible-item (unwrap! (map-get? collectible-items item-id) err-not-found))
         (existing-holding (map-get? collector-holdings {collector: tx-sender, item-id: item-id}))
         (current-quantity (match existing-holding 
                            some-holding (get quantity some-holding)
                            u0))
         (collector-profile (unwrap! (map-get? collector-profiles tx-sender) err-not-found)))
        
        (asserts! (get is-active collectible-item) err-not-found)
        (asserts! (< (get minted-count collectible-item) (get total-supply collectible-item)) err-insufficient-stock)
        
        ;; Transfer STX for item purchase
        (try! (stx-transfer? (get price collectible-item) tx-sender marketplace-owner))
        
        ;; Update item minted count
        (map-set collectible-items item-id
            (merge collectible-item {minted-count: (+ (get minted-count collectible-item) u1)})
        )
        
        ;; Update collector's holdings
        (map-set collector-holdings 
            {collector: tx-sender, item-id: item-id}
            {
                quantity: (+ current-quantity u1),
                acquired-at: stacks-block-height
            }
        )
        
        ;; Update collector profile stats
        (map-set collector-profiles tx-sender
            (merge collector-profile {
                items-owned: (if (is-eq current-quantity u0) 
                             (+ (get items-owned collector-profile) u1)
                             (get items-owned collector-profile))
            })
        )
        
        (ok true)
    )
)

;; Award achievement reward
(define-public (award-achievement (collector principal) (achievement-id uint))
    (let 
        ((achievement-reward (unwrap! (map-get? achievement-rewards achievement-id) err-not-found))
         (already-awarded (default-to false (map-get? collector-achievements {collector: collector, achievement-id: achievement-id})))
         (collector-profile (unwrap! (map-get? collector-profiles collector) err-not-found)))
        
        (asserts! (is-eq tx-sender marketplace-owner) err-owner-only)
        (asserts! (not already-awarded) err-already-exists)
        (asserts! (get is-available achievement-reward) err-not-found)
        
        ;; Mark achievement as unlocked
        (map-set collector-achievements {collector: collector, achievement-id: achievement-id} true)
        
        ;; Update collector profile stats
        (map-set collector-profiles collector
            (merge collector-profile {achievements-unlocked: (+ (get achievements-unlocked collector-profile) u1)})
        )
        
        ;; Award STX reward if applicable
        (if (> (get stx-reward achievement-reward) u0)
            (as-contract (stx-transfer? (get stx-reward achievement-reward) tx-sender collector))
            (ok true)
        )
    )
)

;; Read-only functions

(define-read-only (get-collection (collection-id uint))
    (map-get? collections collection-id)
)

(define-read-only (get-collector-profile (collector principal))
    (map-get? collector-profiles collector)
)

(define-read-only (get-collector-ranking (collector principal) (collection-id uint))
    (map-get? collection-rankings {collector: collector, collection-id: collection-id})
)

(define-read-only (get-collectible-item (item-id uint))
    (map-get? collectible-items item-id)
)

(define-read-only (get-collector-holding (collector principal) (item-id uint))
    (map-get? collector-holdings {collector: collector, item-id: item-id})
)

(define-read-only (get-achievement-reward (achievement-id uint))
    (map-get? achievement-rewards achievement-id)
)

(define-read-only (has-achievement (collector principal) (achievement-id uint))
    (default-to false (map-get? collector-achievements {collector: collector, achievement-id: achievement-id}))
)

(define-read-only (get-next-collection-id)
    (var-get next-collection-id)
)

(define-read-only (get-next-item-id)
    (var-get next-item-id)
)