;; MetaRecord Vault System
;; Decentralized archive management protocol for secure record keeping

;; Administrative access control configuration
(define-constant vault-overseer tx-sender)

;; Error response mappings for system operations
(define-constant ERROR_PAYLOAD_EXCEEDED (err u304))
(define-constant ERROR_AUTH_FAILED (err u305))
(define-constant ERROR_CURATOR_UNKNOWN (err u306))
(define-constant ERROR_ID_CORRUPTED (err u303))
(define-constant ERROR_TAG_REJECTED (err u307))
(define-constant ERROR_PERMISSION_DENIED (err u308))
(define-constant ERROR_SUPERVISOR_ONLY (err u300))
(define-constant ERROR_ENTRY_ABSENT (err u301))
(define-constant ERROR_ENTRY_EXISTS (err u302))

;; Global tracking mechanisms for vault operations
(define-data-var archive-sequence uint u0)

;; Core data repository for archived records
(define-map vault-entries
  { entry-sequence: uint }
  {
    participant-code: (string-ascii 64),
    curator-principal: principal,
    payload-magnitude: uint,
    creation-epoch: uint,
    medical-synopsis: (string-ascii 128),
    classification-tags: (list 10 (string-ascii 32))
  }
)

;; Access control matrix for record permissions
(define-map access-privileges
  { entry-sequence: uint, accessor-principal: principal }
  { privilege-granted: bool }
)

;; Tag format compliance verification routine
(define-private (verify-tag-structure (tag-element (string-ascii 32)))
  (and 
    (> (len tag-element) u0)
    (< (len tag-element) u33)
  )
)

;; Comprehensive tag collection validation mechanism
(define-private (verify-tag-bundle (tag-bundle (list 10 (string-ascii 32))))
  (and
    (> (len tag-bundle) u0)
    (<= (len tag-bundle) u10)
    (is-eq (len (filter verify-tag-structure tag-bundle)) (len tag-bundle))
  )
)

;; Entry existence verification in vault system
(define-private (entry-exists-check? (entry-sequence uint))
  (is-some (map-get? vault-entries { entry-sequence: entry-sequence }))
)

;; Curator ownership validation for specific entries
(define-private (verify-curator-ownership? (entry-sequence uint) (curator-principal principal))
  (match (map-get? vault-entries { entry-sequence: entry-sequence })
    entry-data (is-eq (get curator-principal entry-data) curator-principal)
    false
  )
)

;; Payload size query utility function
(define-private (fetch-payload-size (entry-sequence uint))
  (default-to u0
    (get payload-magnitude
      (map-get? vault-entries { entry-sequence: entry-sequence })
    )
  )
)

;; Archive creation and registration interface
(define-public (create-vault-entry 
  (participant-code (string-ascii 64))
  (payload-magnitude uint)
  (medical-synopsis (string-ascii 128))
  (classification-tags (list 10 (string-ascii 32)))
)
  (let
    (
      (entry-sequence (+ (var-get archive-sequence) u1))
    )
    (asserts! (> (len participant-code) u0) ERROR_ID_CORRUPTED)
    (asserts! (< (len participant-code) u65) ERROR_ID_CORRUPTED)
    (asserts! (> payload-magnitude u0) ERROR_PAYLOAD_EXCEEDED)
    (asserts! (< payload-magnitude u1000000000) ERROR_PAYLOAD_EXCEEDED)
    (asserts! (> (len medical-synopsis) u0) ERROR_ID_CORRUPTED)
    (asserts! (< (len medical-synopsis) u129) ERROR_ID_CORRUPTED)
    (asserts! (verify-tag-bundle classification-tags) ERROR_TAG_REJECTED)

    (map-insert vault-entries
      { entry-sequence: entry-sequence }
      {
        participant-code: participant-code,
        curator-principal: tx-sender,
        payload-magnitude: payload-magnitude,
        creation-epoch: block-height,
        medical-synopsis: medical-synopsis,
        classification-tags: classification-tags
      }
    )

    (map-insert access-privileges
      { entry-sequence: entry-sequence, accessor-principal: tx-sender }
      { privilege-granted: true }
    )

    (var-set archive-sequence entry-sequence)
    (ok entry-sequence)
  )
)

;; Entry creation timestamp retrieval service
(define-public (fetch-entry-epoch (entry-sequence uint))
  (let
    (
      (entry-data (unwrap! (map-get? vault-entries { entry-sequence: entry-sequence }) ERROR_ENTRY_ABSENT))
    )
    (ok (get creation-epoch entry-data))
  )
)

;; Medical synopsis extraction interface
(define-public (extract-medical-synopsis (entry-sequence uint))
  (let
    (
      (entry-data (unwrap! (map-get? vault-entries { entry-sequence: entry-sequence }) ERROR_ENTRY_ABSENT))
    )
    (ok (get medical-synopsis entry-data))
  )
)

;; Curator reassignment administrative function
(define-public (reassign-entry-curator (entry-sequence uint) (new-curator-principal principal))
  (let
    (
      (entry-data (unwrap! (map-get? vault-entries { entry-sequence: entry-sequence }) ERROR_ENTRY_ABSENT))
    )
    (asserts! (entry-exists-check? entry-sequence) ERROR_ENTRY_ABSENT)
    (asserts! (is-eq (get curator-principal entry-data) tx-sender) ERROR_AUTH_FAILED)

    (map-set vault-entries
      { entry-sequence: entry-sequence }
      (merge entry-data { curator-principal: new-curator-principal })
    )
    (ok true)
  )
)

;; Classification tags retrieval service
(define-public (extract-classification-tags (entry-sequence uint))
  (let
    (
      (entry-data (unwrap! (map-get? vault-entries { entry-sequence: entry-sequence }) ERROR_ENTRY_ABSENT))
    )
    (ok (get classification-tags entry-data))
  )
)

;; System-wide archive counter query
(define-public (fetch-total-entries)
  (ok (var-get archive-sequence))
)

;; Access authorization status verification
(define-public (check-access-status (entry-sequence uint) (accessor-principal principal))
  (let
    (
      (access-data (unwrap! (map-get? access-privileges { entry-sequence: entry-sequence, accessor-principal: accessor-principal }) ERROR_PERMISSION_DENIED))
    )
    (ok (get privilege-granted access-data))
  )
)

;; Payload size information retrieval
(define-public (fetch-payload-magnitude (entry-sequence uint))
  (let
    (
      (entry-data (unwrap! (map-get? vault-entries { entry-sequence: entry-sequence }) ERROR_ENTRY_ABSENT))
    )
    (ok (get payload-magnitude entry-data))
  )
)

;; Curator information extraction service
(define-public (identify-entry-curator (entry-sequence uint))
  (let
    (
      (entry-data (unwrap! (map-get? vault-entries { entry-sequence: entry-sequence }) ERROR_ENTRY_ABSENT))
    )
    (ok (get curator-principal entry-data))
  )
)

;; Comprehensive entry metadata modification interface
(define-public (modify-entry-metadata 
  (entry-sequence uint)
  (new-participant-code (string-ascii 64))
  (new-payload-magnitude uint)
  (new-medical-synopsis (string-ascii 128))
  (new-classification-tags (list 10 (string-ascii 32)))
)
  (let
    (
      (entry-data (unwrap! (map-get? vault-entries { entry-sequence: entry-sequence }) ERROR_ENTRY_ABSENT))
    )
    (asserts! (entry-exists-check? entry-sequence) ERROR_ENTRY_ABSENT)
    (asserts! (is-eq (get curator-principal entry-data) tx-sender) ERROR_AUTH_FAILED)
    (asserts! (> (len new-participant-code) u0) ERROR_ID_CORRUPTED)
    (asserts! (< (len new-participant-code) u65) ERROR_ID_CORRUPTED)
    (asserts! (> new-payload-magnitude u0) ERROR_PAYLOAD_EXCEEDED)
    (asserts! (< new-payload-magnitude u1000000000) ERROR_PAYLOAD_EXCEEDED)
    (asserts! (> (len new-medical-synopsis) u0) ERROR_ID_CORRUPTED)
    (asserts! (< (len new-medical-synopsis) u129) ERROR_ID_CORRUPTED)
    (asserts! (verify-tag-bundle new-classification-tags) ERROR_TAG_REJECTED)

    (map-set vault-entries
      { entry-sequence: entry-sequence }
      (merge entry-data { 
        participant-code: new-participant-code, 
        payload-magnitude: new-payload-magnitude, 
        medical-synopsis: new-medical-synopsis, 
        classification-tags: new-classification-tags 
      })
    )
    (ok true)
  )
)

