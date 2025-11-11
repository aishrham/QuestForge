;; QuestForge - Decentralized Gaming Guild Treasury Protocol
;; A guild funding platform for the Stacks blockchain

;; Constants
(define-constant GUILD_MASTER tx-sender)
(define-constant ERR_ACCESS_DENIED (err u100))
(define-constant ERR_QUEST_NOT_FOUND (err u101))
(define-constant ERR_QUEST_ALREADY_EXISTS (err u102))
(define-constant ERR_INSUFFICIENT_EQUIPMENT (err u103))
(define-constant ERR_QUEST_NOT_AVAILABLE (err u104))
(define-constant ERR_QUEST_ALREADY_SPONSORED (err u105))
(define-constant ERR_COMPLETION_FAILED (err u106))
(define-constant ERR_INVALID_VALUE (err u107))
(define-constant ERR_NO_SPONSOR (err u108))
(define-constant ERR_ALREADY_COMPLETED (err u109))
(define-constant ERR_NOT_ADVENTURER (err u110))
(define-constant ERR_NOT_SPONSOR (err u111))
(define-constant ERR_QUEST_EXPIRED (err u112))
(define-constant ERR_RETRIEVAL_FAILED (err u113))

;; Quest states
(define-constant STATE_AVAILABLE u0)
(define-constant STATE_ACTIVE u1)
(define-constant STATE_COMPLETED u2)
(define-constant STATE_EXPIRED u3)

;; Data Variables
(define-data-var quest-index uint u0)
(define-data-var guild-commission-rate uint u250) ;; 2.5% (250 basis points)
(define-data-var total-quests-posted uint u0)
(define-data-var total-treasury-volume uint u0)

;; Data Maps
(define-map quests
    uint
    {
        adventurer: principal,
        sponsor: (optional principal),
        reward-amount: uint,
        equipment-staked: uint,
        bonus-percentage: uint, ;; in basis points (e.g., 500 = 5%)
        time-limit: uint, ;; in blocks
        state: uint,
        posted-at: uint,
        sponsored-at: (optional uint),
        completed-at: (optional uint),
        expiry-block: (optional uint)
    }
)

(define-map adventurer-quest-count principal uint)
(define-map adventurer-total-rewards principal uint)
(define-map sponsor-total-funded principal uint)

;; Read-only functions
(define-read-only (get-quest (quest-id uint))
    (map-get? quests quest-id)
)

(define-read-only (get-quest-index)
    (ok (var-get quest-index))
)

(define-read-only (get-guild-commission)
    (ok (var-get guild-commission-rate))
)

(define-read-only (get-adventurer-quest-count (adventurer principal))
    (default-to u0 (map-get? adventurer-quest-count adventurer))
)

(define-read-only (get-adventurer-total-rewards (adventurer principal))
    (default-to u0 (map-get? adventurer-total-rewards adventurer))
)

(define-read-only (get-sponsor-total-funded (sponsor principal))
    (default-to u0 (map-get? sponsor-total-funded sponsor))
)

(define-read-only (get-total-quests)
    (ok (var-get total-quests-posted))
)

(define-read-only (get-total-treasury-volume)
    (ok (var-get total-treasury-volume))
)

(define-read-only (calculate-quest-reward (quest-id uint))
    (match (map-get? quests quest-id)
        quest-data
        (let
            (
                (base-reward (get reward-amount quest-data))
                (bonus-rate (get bonus-percentage quest-data))
                (bonus-amount (/ (* base-reward bonus-rate) u10000))
                (total-reward (+ base-reward bonus-amount))
            )
            (ok total-reward)
        )
        ERR_QUEST_NOT_FOUND
    )
)

(define-read-only (is-quest-expired (quest-id uint))
    (match (map-get? quests quest-id)
        quest-data
        (match (get expiry-block quest-data)
            expiry-height
            (ok (> stacks-block-height expiry-height))
            (ok false)
        )
        ERR_QUEST_NOT_FOUND
    )
)

;; Private functions
(define-private (increment-quest-index)
    (let ((current-index (var-get quest-index)))
        (var-set quest-index (+ current-index u1))
        current-index
    )
)

(define-private (update-member-stats (member principal) (amount uint) (is-adventurer bool))
    (begin
        (map-set adventurer-quest-count member (+ (get-adventurer-quest-count member) u1))
        (if is-adventurer
            (map-set adventurer-total-rewards member (+ (get-adventurer-total-rewards member) amount))
            (map-set sponsor-total-funded member (+ (get-sponsor-total-funded member) amount))
        )
        true
    )
)

;; Public functions
(define-public (post-quest (reward-amount uint) (equipment-staked uint) (bonus-percentage uint) (time-limit uint))
    (let
        (
            (quest-id (increment-quest-index))
        )
        (asserts! (> reward-amount u0) ERR_INVALID_VALUE)
        (asserts! (>= equipment-staked (/ (* reward-amount u150) u100)) ERR_INSUFFICIENT_EQUIPMENT)
        (asserts! (> time-limit u0) ERR_INVALID_VALUE)
        
        (try! (stx-transfer? equipment-staked tx-sender (as-contract tx-sender)))
        
        (map-set quests quest-id {
            adventurer: tx-sender,
            sponsor: none,
            reward-amount: reward-amount,
            equipment-staked: equipment-staked,
            bonus-percentage: bonus-percentage,
            time-limit: time-limit,
            state: STATE_AVAILABLE,
            posted-at: stacks-block-height,
            sponsored-at: none,
            completed-at: none,
            expiry-block: none
        })
        
        (update-member-stats tx-sender reward-amount true)
        (var-set total-quests-posted (+ (var-get total-quests-posted) u1))
        
        (ok quest-id)
    )
)

(define-public (sponsor-quest (quest-id uint))
    (let
        (
            (quest (unwrap! (map-get? quests quest-id) ERR_QUEST_NOT_FOUND))
            (reward-amount (get reward-amount quest))
            (adventurer (get adventurer quest))
            (time-limit (get time-limit quest))
            (expiry-block (+ stacks-block-height time-limit))
        )
        (asserts! (is-eq (get state quest) STATE_AVAILABLE) ERR_QUEST_ALREADY_SPONSORED)
        (asserts! (is-none (get sponsor quest)) ERR_QUEST_ALREADY_SPONSORED)
        
        (try! (stx-transfer? reward-amount tx-sender adventurer))
        
        (map-set quests quest-id (merge quest {
            sponsor: (some tx-sender),
            state: STATE_ACTIVE,
            sponsored-at: (some stacks-block-height),
            expiry-block: (some expiry-block)
        }))
        
        (update-member-stats tx-sender reward-amount false)
        (var-set total-treasury-volume (+ (var-get total-treasury-volume) reward-amount))
        
        (ok true)
    )
)

(define-public (complete-quest (quest-id uint))
    (let
        (
            (quest (unwrap! (map-get? quests quest-id) ERR_QUEST_NOT_FOUND))
            (adventurer (get adventurer quest))
            (sponsor (unwrap! (get sponsor quest) ERR_NO_SPONSOR))
            (equipment-staked (get equipment-staked quest))
            (reward-amount (unwrap! (calculate-quest-reward quest-id) ERR_COMPLETION_FAILED))
            (guild-commission (/ (* reward-amount (var-get guild-commission-rate)) u10000))
            (sponsor-payment (- reward-amount guild-commission))
        )
        (asserts! (is-eq tx-sender adventurer) ERR_NOT_ADVENTURER)
        (asserts! (is-eq (get state quest) STATE_ACTIVE) ERR_QUEST_NOT_AVAILABLE)
        
        (try! (stx-transfer? sponsor-payment tx-sender sponsor))
        (try! (stx-transfer? guild-commission tx-sender GUILD_MASTER))
        (try! (as-contract (stx-transfer? equipment-staked tx-sender adventurer)))
        
        (map-set quests quest-id (merge quest {
            state: STATE_COMPLETED,
            completed-at: (some stacks-block-height)
        }))
        
        (ok true)
    )
)

(define-public (claim-expired-quest (quest-id uint))
    (let
        (
            (quest (unwrap! (map-get? quests quest-id) ERR_QUEST_NOT_FOUND))
            (sponsor (unwrap! (get sponsor quest) ERR_NO_SPONSOR))
            (equipment-staked (get equipment-staked quest))
            (expiry-block (unwrap! (get expiry-block quest) ERR_NO_SPONSOR))
        )
        (asserts! (is-eq tx-sender sponsor) ERR_NOT_SPONSOR)
        (asserts! (is-eq (get state quest) STATE_ACTIVE) ERR_QUEST_NOT_AVAILABLE)
        (asserts! (> stacks-block-height expiry-block) ERR_QUEST_NOT_AVAILABLE)
        
        (try! (as-contract (stx-transfer? equipment-staked tx-sender sponsor)))
        
        (map-set quests quest-id (merge quest {
            state: STATE_EXPIRED
        }))
        
        (ok true)
    )
)

(define-public (cancel-quest-posting (quest-id uint))
    (let
        (
            (quest (unwrap! (map-get? quests quest-id) ERR_QUEST_NOT_FOUND))
            (adventurer (get adventurer quest))
            (equipment-staked (get equipment-staked quest))
        )
        (asserts! (is-eq tx-sender adventurer) ERR_NOT_ADVENTURER)
        (asserts! (is-eq (get state quest) STATE_AVAILABLE) ERR_QUEST_NOT_AVAILABLE)
        (asserts! (is-none (get sponsor quest)) ERR_QUEST_ALREADY_SPONSORED)
        
        (try! (as-contract (stx-transfer? equipment-staked tx-sender adventurer)))
        
        (map-delete quests quest-id)
        
        (ok true)
    )
)

(define-public (update-guild-commission (new-commission uint))
    (begin
        (asserts! (is-eq tx-sender GUILD_MASTER) ERR_ACCESS_DENIED)
        (asserts! (<= new-commission u1000) ERR_INVALID_VALUE) ;; Max 10%
        (var-set guild-commission-rate new-commission)
        (ok true)
    )
)