;; title: UrbanDAO
;; version: 1.0.0
;; summary: Community planning governance for neighborhood development
;; description: Participatory voting and fund allocation for infrastructure projects

;; =============================================
;; CONSTANTS
;; =============================================

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-PROJECT-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-VOTED (err u104))
(define-constant ERR-VOTING-CLOSED (err u105))
(define-constant ERR-VOTING-ACTIVE (err u106))
(define-constant ERR-INSUFFICIENT-FUNDS (err u107))
(define-constant ERR-PROJECT-NOT-APPROVED (err u108))
(define-constant ERR-ALREADY-FUNDED (err u109))
(define-constant ERR-INVALID-AMOUNT (err u110))
(define-constant ERR-PROJECT-EXISTS (err u111))

;; Project status constants
(define-constant STATUS-PROPOSED u0)
(define-constant STATUS-VOTING u1)
(define-constant STATUS-APPROVED u2)
(define-constant STATUS-REJECTED u3)
(define-constant STATUS-FUNDED u4)
(define-constant STATUS-COMPLETED u5)

;; Voting parameters
(define-constant VOTING-PERIOD u1440) ;; ~10 days in blocks (assuming 10 min blocks)
(define-constant QUORUM-PERCENTAGE u30) ;; 30% of members must vote
(define-constant APPROVAL-THRESHOLD u51) ;; 51% approval needed

;; =============================================
;; DATA VARIABLES
;; =============================================

;; Project counter
(define-data-var project-counter uint u0)

;; Total treasury balance
(define-data-var treasury-balance uint u0)

;; Total member count
(define-data-var member-count uint u0)

;; DAO governance parameters
(define-data-var min-contribution uint u1000000) ;; 1 STX minimum contribution

;; =============================================
;; DATA MAPS
;; =============================================

;; Member registry
(define-map members
    principal
    {
        joined-at: uint,
        voting-power: uint,
        total-contributed: uint,
        proposals-created: uint
    }
)

;; Infrastructure projects
(define-map projects
    uint
    {
        creator: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        category: (string-ascii 50),
        requested-amount: uint,
        status: uint,
        votes-for: uint,
        votes-against: uint,
        voting-start-block: uint,
        voting-end-block: uint,
        funded-amount: uint,
        created-at: uint
    }
)

;; Vote tracking
(define-map votes
    { project-id: uint, voter: principal }
    { vote: bool, voting-power: uint }
)

;; Project priorities (for ranking)
(define-map project-priorities
    uint
    uint
)

;; =============================================
;; PRIVATE FUNCTIONS
;; =============================================

;; Check if caller is a member
(define-private (is-member (account principal))
    (is-some (map-get? members account))
)

;; Check if voting is active for a project
(define-private (is-voting-active (project-id uint))
    (match (map-get? projects project-id)
        project (and
            (is-eq (get status project) STATUS-VOTING)
            (<= stacks-block-height (get voting-end-block project))
        )
        false
    )
)

;; Calculate voting result
(define-private (calculate-voting-result (project-id uint))
    (match (map-get? projects project-id)
        project
        (let (
            (total-votes (+ (get votes-for project) (get votes-against project)))
            (quorum-needed (/ (* (var-get member-count) QUORUM-PERCENTAGE) u100))
        )
            (if (>= total-votes quorum-needed)
                (if (>= (* (get votes-for project) u100) (* total-votes APPROVAL-THRESHOLD))
                    STATUS-APPROVED
                    STATUS-REJECTED
                )
                STATUS-REJECTED
            )
        )
        STATUS-REJECTED
    )
)

;; =============================================
;; PUBLIC FUNCTIONS
;; =============================================

;; Join the DAO as a member with initial contribution
(define-public (join-dao)
    (let (
        (contribution (var-get min-contribution))
    )
        (asserts! (not (is-member tx-sender)) ERR-ALREADY-MEMBER)
        (asserts! (>= (stx-get-balance tx-sender) contribution) ERR-INSUFFICIENT-FUNDS)

        ;; Transfer contribution to contract
        (try! (stx-transfer? contribution tx-sender (as-contract tx-sender)))

        ;; Register member
        (map-set members tx-sender {
            joined-at: stacks-block-height,
            voting-power: u1,
            total-contributed: contribution,
            proposals-created: u0
        })

        ;; Update counters
        (var-set member-count (+ (var-get member-count) u1))
        (var-set treasury-balance (+ (var-get treasury-balance) contribution))

        (ok true)
    )
)

;; Contribute additional funds to treasury
(define-public (contribute (amount uint))
    (begin
        (asserts! (is-member tx-sender) ERR-NOT-MEMBER)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)

        ;; Transfer funds
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))

        ;; Update member contribution
        (match (map-get? members tx-sender)
            member (map-set members tx-sender (merge member {
                total-contributed: (+ (get total-contributed member) amount),
                voting-power: (+ (get voting-power member) u1)
            }))
            false
        )

        ;; Update treasury
        (var-set treasury-balance (+ (var-get treasury-balance) amount))

        (ok true)
    )
)

;; Create a new infrastructure project proposal
(define-public (create-project
    (title (string-ascii 100))
    (description (string-ascii 500))
    (category (string-ascii 50))
    (requested-amount uint)
)
    (let (
        (project-id (+ (var-get project-counter) u1))
    )
        (asserts! (is-member tx-sender) ERR-NOT-MEMBER)
        (asserts! (> requested-amount u0) ERR-INVALID-AMOUNT)

        ;; Create project
        (map-set projects project-id {
            creator: tx-sender,
            title: title,
            description: description,
            category: category,
            requested-amount: requested-amount,
            status: STATUS-PROPOSED,
            votes-for: u0,
            votes-against: u0,
            voting-start-block: u0,
            voting-end-block: u0,
            funded-amount: u0,
            created-at: stacks-block-height
        })

        ;; Update member's proposal count
        (match (map-get? members tx-sender)
            member (map-set members tx-sender (merge member {
                proposals-created: (+ (get proposals-created member) u1)
            }))
            false
        )

        ;; Update project counter
        (var-set project-counter project-id)

        (ok project-id)
    )
)

;; Start voting period for a project (only contract owner or creator)
(define-public (start-voting (project-id uint))
    (match (map-get? projects project-id)
        project (begin
            (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get creator project))) ERR-NOT-AUTHORIZED)
            (asserts! (is-eq (get status project) STATUS-PROPOSED) ERR-VOTING-ACTIVE)

            (map-set projects project-id (merge project {
                status: STATUS-VOTING,
                voting-start-block: stacks-block-height,
                voting-end-block: (+ stacks-block-height VOTING-PERIOD)
            }))

            (ok true)
        )
        ERR-PROJECT-NOT-FOUND
    )
)

;; Cast vote on a project
(define-public (vote (project-id uint) (support bool))
    (let (
        (voter-info (unwrap! (map-get? members tx-sender) ERR-NOT-MEMBER))
        (voting-power (get voting-power voter-info))
    )
        (asserts! (is-voting-active project-id) ERR-VOTING-CLOSED)
        (asserts! (is-none (map-get? votes { project-id: project-id, voter: tx-sender })) ERR-ALREADY-VOTED)

        ;; Record vote
        (map-set votes { project-id: project-id, voter: tx-sender } {
            vote: support,
            voting-power: voting-power
        })

        ;; Update project vote counts
        (match (map-get? projects project-id)
            project (map-set projects project-id (merge project {
                votes-for: (if support (+ (get votes-for project) voting-power) (get votes-for project)),
                votes-against: (if support (get votes-against project) (+ (get votes-against project) voting-power))
            }))
            false
        )

        (ok true)
    )
)

;; Finalize voting and determine outcome
(define-public (finalize-voting (project-id uint))
    (match (map-get? projects project-id)
        project (begin
            (asserts! (is-eq (get status project) STATUS-VOTING) ERR-VOTING-CLOSED)
            (asserts! (> stacks-block-height (get voting-end-block project)) ERR-VOTING-ACTIVE)

            (let (
                (new-status (calculate-voting-result project-id))
            )
                (map-set projects project-id (merge project {
                    status: new-status
                }))

                (ok new-status)
            )
        )
        ERR-PROJECT-NOT-FOUND
    )
)

;; Fund an approved project
(define-public (fund-project (project-id uint))
    (match (map-get? projects project-id)
        project (begin
            (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
            (asserts! (is-eq (get status project) STATUS-APPROVED) ERR-PROJECT-NOT-APPROVED)
            (asserts! (>= (var-get treasury-balance) (get requested-amount project)) ERR-INSUFFICIENT-FUNDS)

            ;; Transfer funds to project creator
            (try! (as-contract (stx-transfer? (get requested-amount project) tx-sender (get creator project))))

            ;; Update project status
            (map-set projects project-id (merge project {
                status: STATUS-FUNDED,
                funded-amount: (get requested-amount project)
            }))

            ;; Update treasury
            (var-set treasury-balance (- (var-get treasury-balance) (get requested-amount project)))

            (ok true)
        )
        ERR-PROJECT-NOT-FOUND
    )
)

;; Mark project as completed (owner or project creator)
(define-public (complete-project (project-id uint))
    (match (map-get? projects project-id)
        project (begin
            (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-eq tx-sender (get creator project))) ERR-NOT-AUTHORIZED)
            (asserts! (is-eq (get status project) STATUS-FUNDED) ERR-PROJECT-NOT-APPROVED)

            (map-set projects project-id (merge project {
                status: STATUS-COMPLETED
            }))

            (ok true)
        )
        ERR-PROJECT-NOT-FOUND
    )
)

;; Set project priority for ranking
(define-public (set-priority (project-id uint) (priority uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-some (map-get? projects project-id)) ERR-PROJECT-NOT-FOUND)

        (map-set project-priorities project-id priority)
        (ok true)
    )
)

;; Update minimum contribution (governance)
(define-public (set-min-contribution (new-min uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (> new-min u0) ERR-INVALID-AMOUNT)

        (var-set min-contribution new-min)
        (ok true)
    )
)

;; =============================================
;; READ-ONLY FUNCTIONS
;; =============================================

;; Get project details
(define-read-only (get-project (project-id uint))
    (map-get? projects project-id)
)

;; Get member details
(define-read-only (get-member (account principal))
    (map-get? members account)
)

;; Get vote details
(define-read-only (get-vote (project-id uint) (voter principal))
    (map-get? votes { project-id: project-id, voter: voter })
)

;; Get project priority
(define-read-only (get-project-priority (project-id uint))
    (default-to u0 (map-get? project-priorities project-id))
)

;; Get treasury balance
(define-read-only (get-treasury-balance)
    (var-get treasury-balance)
)

;; Get total member count
(define-read-only (get-member-count)
    (var-get member-count)
)

;; Get total project count
(define-read-only (get-project-count)
    (var-get project-counter)
)

;; Get minimum contribution
(define-read-only (get-min-contribution)
    (var-get min-contribution)
)

;; Check if account is a member
(define-read-only (check-membership (account principal))
    (is-member account)
)

;; Check if voting is active for project
(define-read-only (check-voting-active (project-id uint))
    (is-voting-active project-id)
)

;; Get project status as string
(define-read-only (get-status-name (status uint))
    (if (is-eq status STATUS-PROPOSED) "proposed"
        (if (is-eq status STATUS-VOTING) "voting"
            (if (is-eq status STATUS-APPROVED) "approved"
                (if (is-eq status STATUS-REJECTED) "rejected"
                    (if (is-eq status STATUS-FUNDED) "funded"
                        (if (is-eq status STATUS-COMPLETED) "completed"
                            "unknown"
                        )
                    )
                )
            )
        )
    )
)

;; Get voting statistics for a project
(define-read-only (get-voting-stats (project-id uint))
    (match (map-get? projects project-id)
        project (some {
            votes-for: (get votes-for project),
            votes-against: (get votes-against project),
            total-votes: (+ (get votes-for project) (get votes-against project)),
            voting-end-block: (get voting-end-block project),
            status: (get status project)
        })
        none
    )
)
