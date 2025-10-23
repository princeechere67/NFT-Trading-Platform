;; NFT Marketplace with Minting and Trading Smart Contract
;; A comprehensive non-fungible token smart contract that enables NFT creation, ownership management,
;; marketplace trading with royalty fees, access control for authorized minters, and administrative
;; controls for contract configuration including metadata management and minting caps.

;; Define the non-fungible token with unique identifier
(define-non-fungible-token digital-collectible uint)

;; Error constants for contract operations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-NOT-TOKEN-OWNER (err u101))
(define-constant ERR-TOKEN-NOT-FOUND (err u102))
(define-constant ERR-METADATA-FROZEN (err u103))
(define-constant ERR-MINT-LIMIT-REACHED (err u104))
(define-constant ERR-BATCH-SIZE-EXCEEDED (err u105))
(define-constant ERR-MINTING-DISABLED (err u106))
(define-constant ERR-INVALID-PERCENTAGE (err u107))
(define-constant ERR-TOKEN-ALREADY-EXISTS (err u108))
(define-constant ERR-INSUFFICIENT-PAYMENT (err u109))
(define-constant ERR-TRANSFER-FAILED (err u110))

;; Contract owner set at deployment
(define-constant contract-owner tx-sender)

;; State variables for contract configuration
(define-data-var current-token-id uint u0)
(define-data-var metadata-base-uri (string-ascii 256) "https://api.stellarforge.space/cosmos/")
(define-data-var is-metadata-frozen bool false)
(define-data-var maximum-supply uint u10000)
(define-data-var is-minting-enabled bool true)
(define-data-var royalty-basis-points uint u500)
(define-data-var royalty-recipient principal tx-sender)
(define-data-var mint-price-micro-stx uint u0)

;; Data maps for token metadata storage
(define-map token-metadata uint {
    name: (string-ascii 64),
    description: (string-ascii 256),
    category: (string-ascii 256),
    attributes: (string-ascii 512)
})

;; Data maps for approval and authorization management
(define-map operator-approvals {owner: principal, operator: principal} bool)
(define-map single-token-approvals uint principal)
(define-map owner-token-balance principal uint)
(define-map authorized-minters principal bool)
(define-map listing-prices uint uint)
(define-map transfer-locks uint bool)

;; Helper function to verify token ownership
(define-private (check-token-ownership (token-id uint) (account principal))
    (is-eq account (unwrap! (nft-get-owner? digital-collectible token-id) false)))

;; Helper function to check operator approval status
(define-private (check-operator-approval (owner principal) (operator principal))
    (default-to false (map-get? operator-approvals {owner: owner, operator: operator})))

;; Helper function to check single token approval
(define-private (check-single-approval (token-id uint) (account principal))
    (match (map-get? single-token-approvals token-id)
        approved-account (is-eq approved-account account)
        false))

;; Helper function to verify authorized minter status
(define-private (check-minter-authorization (account principal))
    (default-to false (map-get? authorized-minters account)))

;; Helper function to update token balance for an owner
(define-private (adjust-owner-balance (owner principal) (change int))
    (let ((balance (default-to u0 (map-get? owner-token-balance owner))))
        (if (> change 0)
            (map-set owner-token-balance owner (+ balance (to-uint change)))
            (map-set owner-token-balance owner (if (>= balance (to-uint (- change))) 
                                                (- balance (to-uint (- change))) 
                                                u0)))))

;; Helper function to calculate marketplace royalty fee
(define-private (compute-royalty-amount (sale-price uint))
    (/ (* sale-price (var-get royalty-basis-points)) u10000))

;; Helper function for batch minting operations
(define-private (batch-mint-helper (recipient principal))
    (map-set authorized-minters recipient true))

;; Validation function to ensure string is not empty
(define-private (validate-string-not-empty (input (string-ascii 256)))
    (> (len input) u0))

;; Validation function to ensure principal is not contract itself
(define-private (validate-principal-not-contract (account principal))
    (not (is-eq account (as-contract tx-sender))))

;; Validation function to ensure price is reasonable
(define-private (validate-price-reasonable (price uint))
    (and (>= price u0) (<= price u1000000000000)))

;; Validation function to ensure percentage is valid
(define-private (validate-percentage (percentage uint))
    (and (>= percentage u0) (<= percentage u10000)))

;; Read-only function to get the most recently minted token ID
(define-read-only (get-current-token-id)
    (ok (var-get current-token-id)))

;; Read-only function to construct full metadata URI for a token
(define-read-only (get-token-uri (token-id uint))
    (ok (concat (var-get metadata-base-uri) (int-to-ascii (to-int token-id)))))

;; Read-only function to get token owner
(define-read-only (get-token-owner (token-id uint))
    (ok (nft-get-owner? digital-collectible token-id)))

;; Read-only function to retrieve token metadata
(define-read-only (get-token-metadata (token-id uint))
    (map-get? token-metadata token-id))

;; Read-only function to get maximum supply limit
(define-read-only (get-maximum-supply)
    (ok (var-get maximum-supply)))

;; Read-only function to get base URI for metadata
(define-read-only (get-metadata-base-uri)
    (ok (var-get metadata-base-uri)))

;; Read-only function to check if minting is currently enabled
(define-read-only (get-minting-status)
    (ok (var-get is-minting-enabled)))

;; Read-only function to get royalty configuration
(define-read-only (get-royalty-info)
    (ok {percentage: (var-get royalty-basis-points), recipient: (var-get royalty-recipient)}))

;; Read-only function to get current mint price
(define-read-only (get-mint-price)
    (ok (var-get mint-price-micro-stx)))

;; Read-only function to get token balance for an owner
(define-read-only (get-balance (owner principal))
    (ok (default-to u0 (map-get? owner-token-balance owner))))

;; Read-only function to get approved address for a specific token
(define-read-only (get-approved-address (token-id uint))
    (map-get? single-token-approvals token-id))

;; Read-only function to check operator approval status
(define-read-only (is-approved-operator (owner principal) (operator principal))
    (check-operator-approval owner operator))

;; Read-only function to get total number of tokens minted
(define-read-only (get-total-supply)
    (ok (var-get current-token-id)))

;; Read-only function to get listing price for a token
(define-read-only (get-listing-price (token-id uint))
    (map-get? listing-prices token-id))

;; Read-only function to check if token is locked from transfers
(define-read-only (is-token-locked (token-id uint))
    (default-to false (map-get? transfer-locks token-id)))

;; Public function for contract owner to mint new tokens
(define-public (mint-token (recipient principal) (token-name (string-ascii 64)) (token-description (string-ascii 256)) (token-category (string-ascii 256)) (token-attributes (string-ascii 512)))
    (let 
        (
            (new-token-id (+ (var-get current-token-id) u1))
            (minting-cost (var-get mint-price-micro-stx))
        )
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (var-get is-minting-enabled) ERR-MINTING-DISABLED)
        (asserts! (<= new-token-id (var-get maximum-supply)) ERR-MINT-LIMIT-REACHED)
        (asserts! (validate-principal-not-contract recipient) ERR-INVALID-PERCENTAGE)
        (asserts! (validate-string-not-empty token-name) ERR-INVALID-PERCENTAGE)
        (asserts! (validate-string-not-empty token-description) ERR-INVALID-PERCENTAGE)
        (asserts! (validate-string-not-empty token-category) ERR-INVALID-PERCENTAGE)
        (asserts! (>= (len token-attributes) u0) ERR-INVALID-PERCENTAGE)
        (if (> minting-cost u0)
            (try! (stx-transfer? minting-cost tx-sender (var-get royalty-recipient)))
            true)
        (try! (nft-mint? digital-collectible new-token-id recipient))
        (map-set token-metadata new-token-id {
            name: token-name,
            description: token-description, 
            category: token-category,
            attributes: token-attributes
        })
        (adjust-owner-balance recipient 1)
        (var-set current-token-id new-token-id)
        (ok new-token-id)))

;; Public function for authorized minters to create tokens
(define-public (public-mint-token (token-name (string-ascii 64)) (token-description (string-ascii 256)) (token-category (string-ascii 256)) (token-attributes (string-ascii 512)))
    (let 
        (
            (new-token-id (+ (var-get current-token-id) u1))
            (minting-cost (var-get mint-price-micro-stx))
        )
        (asserts! (var-get is-minting-enabled) ERR-MINTING-DISABLED)
        (asserts! (or (check-minter-authorization tx-sender) (is-eq (var-get mint-price-micro-stx) u0)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= new-token-id (var-get maximum-supply)) ERR-MINT-LIMIT-REACHED)
        (asserts! (validate-string-not-empty token-name) ERR-INVALID-PERCENTAGE)
        (asserts! (validate-string-not-empty token-description) ERR-INVALID-PERCENTAGE)
        (asserts! (validate-string-not-empty token-category) ERR-INVALID-PERCENTAGE)
        (asserts! (>= (len token-attributes) u0) ERR-INVALID-PERCENTAGE)
        (if (> minting-cost u0)
            (try! (stx-transfer? minting-cost tx-sender (var-get royalty-recipient)))
            true)
        (try! (nft-mint? digital-collectible new-token-id tx-sender))
        (map-set token-metadata new-token-id {
            name: token-name,
            description: token-description, 
            category: token-category,
            attributes: token-attributes
        })
        (adjust-owner-balance tx-sender 1)
        (var-set current-token-id new-token-id)
        (ok new-token-id)))

;; Public function to transfer token ownership with lock check
(define-public (transfer-token (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (var-get is-minting-enabled) ERR-MINTING-DISABLED)
        (asserts! (not (is-token-locked token-id)) ERR-TRANSFER-FAILED)
        (asserts! (validate-principal-not-contract recipient) ERR-INVALID-PERCENTAGE)
        (asserts! (not (is-eq sender recipient)) ERR-INVALID-PERCENTAGE)
        (asserts! (or (is-eq tx-sender sender) (check-operator-approval sender tx-sender) (check-single-approval token-id tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (map-delete single-token-approvals token-id)
        (adjust-owner-balance sender -1)
        (adjust-owner-balance recipient 1)
        (nft-transfer? digital-collectible token-id sender recipient)))

;; Public function to transfer token with additional data
(define-public (safe-transfer-token (token-id uint) (sender principal) (recipient principal) (memo-data (buff 34)))
    (begin
        (try! (transfer-token token-id sender recipient))
        (print memo-data)
        (ok true)))

;; Public function to approve specific address for token transfer
(define-public (approve-token-spender (token-id uint) (spender principal))
    (let ((token-owner (unwrap! (nft-get-owner? digital-collectible token-id) ERR-TOKEN-NOT-FOUND)))
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (asserts! (validate-principal-not-contract spender) ERR-INVALID-PERCENTAGE)
        (asserts! (not (is-eq spender token-owner)) ERR-INVALID-PERCENTAGE)
        (ok (map-set single-token-approvals token-id spender))))

;; Public function to set operator approval for all tokens
(define-public (set-approval-for-all (operator principal) (approved bool))
    (begin
        (asserts! (validate-principal-not-contract operator) ERR-INVALID-PERCENTAGE)
        (asserts! (not (is-eq operator tx-sender)) ERR-INVALID-PERCENTAGE)
        (ok (map-set operator-approvals {owner: tx-sender, operator: operator} approved))))

;; Public function to burn a token permanently
(define-public (burn-token (token-id uint))
    (let ((token-owner (unwrap! (nft-get-owner? digital-collectible token-id) ERR-TOKEN-NOT-FOUND)))
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (asserts! (not (is-token-locked token-id)) ERR-TRANSFER-FAILED)
        (adjust-owner-balance token-owner -1)
        (map-delete token-metadata token-id)
        (map-delete single-token-approvals token-id)
        (map-delete listing-prices token-id)
        (map-delete transfer-locks token-id)
        (nft-burn? digital-collectible token-id token-owner)))

;; Public function to list token for sale in marketplace
(define-public (list-token-for-sale (token-id uint) (price uint))
    (let ((token-owner (unwrap! (nft-get-owner? digital-collectible token-id) ERR-TOKEN-NOT-FOUND)))
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (asserts! (> price u0) ERR-INVALID-PERCENTAGE)
        (ok (map-set listing-prices token-id price))))

;; Public function to remove token from marketplace
(define-public (unlist-token-from-sale (token-id uint))
    (let ((token-owner (unwrap! (nft-get-owner? digital-collectible token-id) ERR-TOKEN-NOT-FOUND)))
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (ok (map-delete listing-prices token-id))))

;; Public function to purchase listed token from marketplace
(define-public (purchase-token (token-id uint))
    (let 
        (
            (token-owner (unwrap! (nft-get-owner? digital-collectible token-id) ERR-TOKEN-NOT-FOUND))
            (sale-price (unwrap! (map-get? listing-prices token-id) ERR-TOKEN-NOT-FOUND))
            (royalty-fee (compute-royalty-amount sale-price))
            (seller-payment (- sale-price royalty-fee))
        )
        (asserts! (not (is-eq tx-sender token-owner)) ERR-NOT-TOKEN-OWNER)
        (try! (stx-transfer? royalty-fee tx-sender (var-get royalty-recipient)))
        (try! (stx-transfer? seller-payment tx-sender token-owner))
        (try! (transfer-token token-id token-owner tx-sender))
        (map-delete listing-prices token-id)
        (ok true)))

;; Admin function to disable minting
(define-public (disable-minting)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (ok (var-set is-minting-enabled false))))

;; Admin function to enable minting
(define-public (enable-minting)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (ok (var-set is-minting-enabled true))))

;; Admin function to set mint price
(define-public (configure-mint-price (new-price uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-price-reasonable new-price) ERR-INVALID-PERCENTAGE)
        (ok (var-set mint-price-micro-stx new-price))))

;; Admin function to add authorized minter
(define-public (add-authorized-minter (minter principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-not-contract minter) ERR-INVALID-PERCENTAGE)
        (asserts! (not (is-eq minter contract-owner)) ERR-INVALID-PERCENTAGE)
        (ok (map-set authorized-minters minter true))))

;; Admin function to remove authorized minter
(define-public (remove-authorized-minter (minter principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-not-contract minter) ERR-INVALID-PERCENTAGE)
        (ok (map-delete authorized-minters minter))))

;; Admin function to add multiple authorized minters
(define-public (batch-add-authorized-minters (minters (list 50 principal)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (ok (map batch-mint-helper minters))))

;; Admin function to lock token from transfers
(define-public (lock-token-transfers (token-id uint))
    (let ((token-owner (unwrap! (nft-get-owner? digital-collectible token-id) ERR-TOKEN-NOT-FOUND)))
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (ok (map-set transfer-locks token-id true))))

;; Admin function to unlock token for transfers
(define-public (unlock-token-transfers (token-id uint))
    (let ((token-owner (unwrap! (nft-get-owner? digital-collectible token-id) ERR-TOKEN-NOT-FOUND)))
        (asserts! (is-eq tx-sender token-owner) ERR-NOT-TOKEN-OWNER)
        (ok (map-delete transfer-locks token-id))))

;; Admin function to configure royalty percentage
(define-public (configure-royalty-percentage (new-percentage uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= new-percentage u2000) ERR-INVALID-PERCENTAGE)
        (ok (var-set royalty-basis-points new-percentage))))

;; Admin function to set royalty recipient address
(define-public (configure-royalty-recipient (new-recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (validate-principal-not-contract new-recipient) ERR-INVALID-PERCENTAGE)
        (ok (var-set royalty-recipient new-recipient))))

;; Admin function for emergency fund withdrawal
(define-public (emergency-withdraw-funds)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (let ((contract-balance (stx-get-balance (as-contract tx-sender))))
            (if (> contract-balance u0)
                (match (stx-transfer? contract-balance (as-contract tx-sender) contract-owner)
                    success (ok contract-balance)
                    error (err error))
                (ok u0)))))

;; Admin function to update metadata base URI
(define-public (update-metadata-base-uri (new-uri (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (var-get is-metadata-frozen)) ERR-METADATA-FROZEN)
        (asserts! (validate-string-not-empty new-uri) ERR-INVALID-PERCENTAGE)
        (ok (var-set metadata-base-uri new-uri))))

;; Admin function to permanently freeze metadata URI
(define-public (freeze-metadata-uri)
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (ok (var-set is-metadata-frozen true))))

;; Admin function to update maximum supply limit
(define-public (configure-maximum-supply (new-limit uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (> new-limit u0) ERR-INVALID-PERCENTAGE)
        (asserts! (>= new-limit (var-get current-token-id)) ERR-INVALID-PERCENTAGE)
        (ok (var-set maximum-supply new-limit))))

;; Admin function to batch mint multiple tokens to same recipient
(define-public (batch-mint-tokens (recipient principal) (quantity uint) (base-name (string-ascii 50)) (token-description (string-ascii 256)) (token-category (string-ascii 256)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (<= quantity u10) ERR-BATCH-SIZE-EXCEEDED)
        (asserts! (<= (+ (var-get current-token-id) quantity) (var-get maximum-supply)) ERR-MINT-LIMIT-REACHED)
        (fold batch-mint-fold (list u1 u2 u3 u4 u5 u6 u7 u8 u9 u10) {
            recipient: recipient,
            base-name: base-name,
            description: token-description,
            category: token-category,
            quantity: quantity,
            counter: u0,
            success: true
        })
        (ok quantity)))

;; Helper function for batch minting iteration
(define-private (batch-mint-fold (iteration uint) (data {recipient: principal, base-name: (string-ascii 50), description: (string-ascii 256), category: (string-ascii 256), quantity: uint, counter: uint, success: bool}))
    (if (and (get success data) (<= (+ (get counter data) u1) (get quantity data)))
        (let ((token-name (default-to "Token" (as-max-len? (concat (get base-name data) " ") u64))))
            (match (mint-token (get recipient data) token-name (get description data) (get category data) "")
                success (merge data {counter: (+ (get counter data) u1)})
                error (merge data {success: false})))
        data))

;; Contract initialization
(begin
    (print "NFT Marketplace contract deployed successfully")
    (print {contract-owner: contract-owner, maximum-supply: (var-get maximum-supply)}))