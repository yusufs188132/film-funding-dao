;; Film Funding DAO - Decentralized Film Production Financing
;; Enables transparent crowdfunding and governance for independent films

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-amount (err u105))
(define-constant err-proposal-not-active (err u106))
(define-constant err-proposal-not-funded (err u107))
(define-constant err-milestone-not-found (err u108))
(define-constant err-milestone-already-approved (err u109))
(define-constant err-voting-ended (err u110))
(define-constant err-voting-not-ended (err u111))
(define-constant err-already-voted (err u112))
(define-constant err-invalid-milestone (err u113))
(define-constant err-funds-released (err u114))
(define-constant err-no-shares (err u115))
(define-constant err-invalid-status (err u116))

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var nft-counter uint u0)
(define-data-var milestone-counter uint u0)
(define-data-var vote-counter uint u0)
(define-data-var minimum-quorum uint u1000000) ;; 1 STX minimum quorum
(define-data-var voting-period uint u1440) ;; blocks (~10 days)

;; NFT Definition
(define-non-fungible-token film-investment-share uint)

;; Data Maps
(define-map proposals
  { proposal-id: uint }
  {
    filmmaker: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    funding-goal: uint,
    total-raised: uint,
    status: (string-ascii 20),
    created-at: uint,
    funded-at: uint,
    total-milestones: uint
  }
)

(define-map proposal-investments
  { proposal-id: uint, investor: principal }
  { amount: uint, nft-id: uint }
)

(define-map nft-metadata
  { nft-id: uint }
  {
    proposal-id: uint,
    investor: principal,
    investment-amount: uint,
    share-percentage: uint,
    minted-at: uint
  }
)

(define-map milestones
  { proposal-id: uint, milestone-id: uint }
  {
    title: (string-ascii 100),
    description: (string-utf8 300),
    funding-amount: uint,
    status: (string-ascii 20),
    approved: bool,
    submitted-at: uint,
    vote-id: uint
  }
)

(define-map votes
  { vote-id: uint }
  {
    proposal-id: uint,
    milestone-id: uint,
    vote-type: (string-ascii 20),
    yes-votes: uint,
    no-votes: uint,
    end-block: uint,
    executed: bool
  }
)

(define-map voter-registry
  { vote-id: uint, voter: principal }
  { vote-weight: uint, choice: bool }
)

(define-map revenue-tracking
  { proposal-id: uint }
  { total-revenue: uint, distributed-revenue: uint }
)

(define-map investor-claims
  { proposal-id: uint, investor: principal }
  { claimed-amount: uint }
)

;; Read-Only Functions
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals { proposal-id: proposal-id })
)

(define-read-only (get-investment (proposal-id uint) (investor principal))
  (map-get? proposal-investments { proposal-id: proposal-id, investor: investor })
)

(define-read-only (get-nft-metadata (nft-id uint))
  (map-get? nft-metadata { nft-id: nft-id })
)

(define-read-only (get-milestone (proposal-id uint) (milestone-id uint))
  (map-get? milestones { proposal-id: proposal-id, milestone-id: milestone-id })
)

(define-read-only (get-vote (vote-id uint))
  (map-get? votes { vote-id: vote-id })
)

(define-read-only (get-voter-choice (vote-id uint) (voter principal))
  (map-get? voter-registry { vote-id: vote-id, voter: voter })
)

(define-read-only (get-revenue-info (proposal-id uint))
  (map-get? revenue-tracking { proposal-id: proposal-id })
)

(define-read-only (get-investor-claims (proposal-id uint) (investor principal))
  (map-get? investor-claims { proposal-id: proposal-id, investor: investor })
)

(define-read-only (get-proposal-counter)
  (var-get proposal-counter)
)

(define-read-only (get-nft-counter)
  (var-get nft-counter)
)

(define-read-only (calculate-vote-weight (proposal-id uint) (voter principal))
  (let
    (
      (investment-data (get-investment proposal-id voter))
    )
    (match investment-data
      investment (get amount investment)
      u0
    )
  )
)

;; Public Functions

;; Create a new film project proposal
(define-public (create-proposal 
  (title (string-ascii 100))
  (description (string-utf8 500))
  (funding-goal uint)
  (total-milestones uint))
  (let
    (
      (new-proposal-id (+ (var-get proposal-counter) u1))
    )
    (asserts! (> funding-goal u0) err-invalid-amount)
    (asserts! (> total-milestones u0) err-invalid-milestone)
    
    (map-set proposals
      { proposal-id: new-proposal-id }
      {
        filmmaker: tx-sender,
        title: title,
        description: description,
        funding-goal: funding-goal,
        total-raised: u0,
        status: "active",
        created-at: stacks-block-height,
        funded-at: u0,
        total-milestones: total-milestones
      }
    )
    
    (var-set proposal-counter new-proposal-id)
    (ok new-proposal-id)
  )
)

;; Invest in a film proposal and receive NFT shares
(define-public (invest-in-proposal (proposal-id uint) (amount uint))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (current-investment (default-to { amount: u0, nft-id: u0 } 
        (get-investment proposal-id tx-sender)))
      (new-total (+ (get total-raised proposal) amount))
      (new-investor-total (+ (get amount current-investment) amount))
      (new-nft-id (+ (var-get nft-counter) u1))
    )
    (asserts! (is-eq (get status proposal) "active") err-proposal-not-active)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer investment amount
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Mint NFT for this investment
    (try! (nft-mint? film-investment-share new-nft-id tx-sender))
    
    ;; Update NFT metadata
    (map-set nft-metadata
      { nft-id: new-nft-id }
      {
        proposal-id: proposal-id,
        investor: tx-sender,
        investment-amount: amount,
        share-percentage: u0, ;; Calculate after funding complete
        minted-at: stacks-block-height
      }
    )
    
    ;; Update investment record
    (map-set proposal-investments
      { proposal-id: proposal-id, investor: tx-sender }
      { amount: new-investor-total, nft-id: new-nft-id }
    )
    
    ;; Update proposal
    (map-set proposals
      { proposal-id: proposal-id }
      (merge proposal { total-raised: new-total })
    )
    
    (var-set nft-counter new-nft-id)
    
    ;; Check if funding goal reached
    (if (>= new-total (get funding-goal proposal))
      (begin
        (map-set proposals
          { proposal-id: proposal-id }
          (merge proposal { 
            total-raised: new-total,
            status: "funded",
            funded-at: stacks-block-height
          })
        )
        (ok { funded: true, nft-id: new-nft-id })
      )
      (ok { funded: false, nft-id: new-nft-id })
    )
  )
)

;; Filmmaker submits milestone for approval
(define-public (submit-milestone
  (proposal-id uint)
  (milestone-id uint)
  (title (string-ascii 100))
  (description (string-utf8 300))
  (funding-amount uint))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (new-vote-id (+ (var-get vote-counter) u1))
    )
    (asserts! (is-eq tx-sender (get filmmaker proposal)) err-unauthorized)
    (asserts! (is-eq (get status proposal) "funded") err-proposal-not-funded)
    (asserts! (<= milestone-id (get total-milestones proposal)) err-invalid-milestone)
    (asserts! (> funding-amount u0) err-invalid-amount)
    
    ;; Create milestone
    (map-set milestones
      { proposal-id: proposal-id, milestone-id: milestone-id }
      {
        title: title,
        description: description,
        funding-amount: funding-amount,
        status: "pending",
        approved: false,
        submitted-at: stacks-block-height,
        vote-id: new-vote-id
      }
    )
    
    ;; Create vote for milestone
    (map-set votes
      { vote-id: new-vote-id }
      {
        proposal-id: proposal-id,
        milestone-id: milestone-id,
        vote-type: "milestone-approval",
        yes-votes: u0,
        no-votes: u0,
        end-block: (+ stacks-block-height (var-get voting-period)),
        executed: false
      }
    )
    
    (var-set vote-counter new-vote-id)
    (ok new-vote-id)
  )
)

;; Vote on milestone approval
(define-public (vote-on-milestone (vote-id uint) (support bool))
  (let
    (
      (vote-data (unwrap! (get-vote vote-id) err-not-found))
      (proposal-id (get proposal-id vote-data))
      (vote-weight (calculate-vote-weight proposal-id tx-sender))
      (existing-vote (get-voter-choice vote-id tx-sender))
    )
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (> vote-weight u0) err-no-shares)
    (asserts! (<= stacks-block-height (get end-block vote-data)) err-voting-ended)
    
    ;; Record vote
    (map-set voter-registry
      { vote-id: vote-id, voter: tx-sender }
      { vote-weight: vote-weight, choice: support }
    )
    
    ;; Update vote totals
    (map-set votes
      { vote-id: vote-id }
      (if support
        (merge vote-data { yes-votes: (+ (get yes-votes vote-data) vote-weight) })
        (merge vote-data { no-votes: (+ (get no-votes vote-data) vote-weight) })
      )
    )
    
    (ok true)
  )
)

;; Execute milestone vote and release funds if approved
(define-public (execute-milestone-vote (vote-id uint))
  (let
    (
      (vote-data (unwrap! (get-vote vote-id) err-not-found))
      (proposal-id (get proposal-id vote-data))
      (milestone-id (get milestone-id vote-data))
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (milestone (unwrap! (get-milestone proposal-id milestone-id) err-milestone-not-found))
    )
    (asserts! (> stacks-block-height (get end-block vote-data)) err-voting-not-ended)
    (asserts! (not (get executed vote-data)) err-funds-released)
    
    ;; Check if vote passed
    (let
      (
        (vote-passed (> (get yes-votes vote-data) (get no-votes vote-data)))
        (quorum-met (>= (+ (get yes-votes vote-data) (get no-votes vote-data)) 
                       (var-get minimum-quorum)))
      )
      (if (and vote-passed quorum-met)
        (begin
          ;; Approve milestone
          (map-set milestones
            { proposal-id: proposal-id, milestone-id: milestone-id }
            (merge milestone { status: "approved", approved: true })
          )
          
          ;; Release funds to filmmaker
          (try! (as-contract (stx-transfer? 
            (get funding-amount milestone)
            tx-sender
            (get filmmaker proposal))))
          
          ;; Mark vote as executed
          (map-set votes
            { vote-id: vote-id }
            (merge vote-data { executed: true })
          )
          
          (ok { approved: true, funds-released: (get funding-amount milestone) })
        )
        (begin
          ;; Reject milestone
          (map-set milestones
            { proposal-id: proposal-id, milestone-id: milestone-id }
            (merge milestone { status: "rejected" })
          )
          
          (map-set votes
            { vote-id: vote-id }
            (merge vote-data { executed: true })
          )
          
          (ok { approved: false, funds-released: u0 })
        )
      )
    )
  )
)

;; Record film revenue for distribution
(define-public (record-revenue (proposal-id uint) (amount uint))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (current-revenue (default-to { total-revenue: u0, distributed-revenue: u0 }
        (get-revenue-info proposal-id)))
    )
    (asserts! (is-eq tx-sender (get filmmaker proposal)) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Transfer revenue to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Update revenue tracking
    (map-set revenue-tracking
      { proposal-id: proposal-id }
      (merge current-revenue { 
        total-revenue: (+ (get total-revenue current-revenue) amount)
      })
    )
    
    (ok true)
  )
)

;; Investors claim their share of revenue
(define-public (claim-revenue (proposal-id uint))
  (let
    (
      (proposal (unwrap! (get-proposal proposal-id) err-not-found))
      (investment (unwrap! (get-investment proposal-id tx-sender) err-no-shares))
      (revenue-info (unwrap! (get-revenue-info proposal-id) err-not-found))
      (claims (default-to { claimed-amount: u0 } 
        (get-investor-claims proposal-id tx-sender)))
      (investor-share (/ (* (get total-revenue revenue-info) (get amount investment)) 
                        (get total-raised proposal)))
      (claimable-amount (- investor-share (get claimed-amount claims)))
    )
    (asserts! (> claimable-amount u0) err-invalid-amount)
    
    ;; Transfer revenue share to investor
    (try! (as-contract (stx-transfer? claimable-amount tx-sender tx-sender)))
    
    ;; Update claims
    (map-set investor-claims
      { proposal-id: proposal-id, investor: tx-sender }
      { claimed-amount: investor-share }
    )
    
    ;; Update distributed revenue
    (map-set revenue-tracking
      { proposal-id: proposal-id }
      (merge revenue-info { 
        distributed-revenue: (+ (get distributed-revenue revenue-info) claimable-amount)
      })
    )
    
    (ok claimable-amount)
  )
)

;; Transfer investment NFT
(define-public (transfer-nft (nft-id uint) (recipient principal))
  (let
    (
      (metadata (unwrap! (get-nft-metadata nft-id) err-not-found))
    )
    (try! (nft-transfer? film-investment-share nft-id tx-sender recipient))
    
    ;; Update investment records
    (let
      (
        (proposal-id (get proposal-id metadata))
        (amount (get investment-amount metadata))
      )
      ;; Remove from sender
      (map-delete proposal-investments 
        { proposal-id: proposal-id, investor: tx-sender })
      
      ;; Add to recipient
      (map-set proposal-investments
        { proposal-id: proposal-id, investor: recipient }
        { amount: amount, nft-id: nft-id }
      )
      
      ;; Update NFT metadata
      (map-set nft-metadata
        { nft-id: nft-id }
        (merge metadata { investor: recipient })
      )
    )
    
    (ok true)
  )
)

;; Admin function to update voting parameters
(define-public (update-voting-period (new-period uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set voting-period new-period)
    (ok true)
  )
)

(define-public (update-minimum-quorum (new-quorum uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set minimum-quorum new-quorum)
    (ok true)
  )
)

;; title: film-funding-dao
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

