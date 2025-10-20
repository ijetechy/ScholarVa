;; ScholarVault Smart Contract - Digital Archive Preservation Initiative

;; Define archive preservation states
(define-constant ARCHIVAL-CATALOGING u1)
(define-constant ARCHIVAL-PRESERVED u2)
(define-constant ARCHIVAL-CORRUPTED u3)
(define-constant ARCHIVAL-OUTDATED u4)

;; Error constants
(define-constant ERR_ARCHIVE_NOT_FOUND (err u400))
(define-constant ERR_ENDOWMENT_SATURATED (err u401))
(define-constant ERR_ARCHIVE_CORRUPTED (err u402))
(define-constant ERR_NOT_ARCHIVIST_LEAD (err u403))
(define-constant ERR_VOLUMES_INCOMPLETE (err u404))
(define-constant ERR_INVALID_ENDOWMENT (err u405))
(define-constant ERR_INVALID_VOLUMES (err u406))
(define-constant ERR_INVALID_PATRONAGE (err u407))
(define-constant ERR_INVALID_ARCHIVE_ID (err u408))
(define-constant ERR_INVALID_ARCHIVAL (err u409))
(define-constant ERR_ARCHIVE_OUTDATED (err u410))
(define-constant ERR_INVALID_PRESERVATION_WINDOW (err u411))

(define-map digital-archives 
    uint 
    {
        archivist-lead: principal, 
        endowment-required: uint, 
        patronage-accumulated: uint, 
        collection-volumes: uint, 
        volumes-digitized: uint,
        archival: uint,
        corrupted: bool,
        preservation-cutoff: uint
    })

(define-map patron-contributions 
    {
        archive-id: uint, 
        patron: principal
    } 
    uint)

(define-data-var archive-counter uint u0)

;; Validation helper functions
(define-private (is-valid-endowment (endowment uint))
    (> endowment u0))

(define-private (is-valid-volumes (volumes uint))
    (and (> volumes u0) (<= volumes u10)))

(define-private (is-valid-preservation-window (window uint))
    (and 
        (> window u0)
        (<= window u52560)
    ))

(define-private (is-valid-archive-id (archive-id uint))
    (< archive-id (var-get archive-counter)))

(define-private (is-cataloging (archive uint))
    (let ((archive-data (unwrap! (map-get? digital-archives archive) false)))
        (is-eq (get archival archive-data) ARCHIVAL-CATALOGING)))

(define-private (is-outdated (archive uint))
    (let ((archive-data (unwrap! (map-get? digital-archives archive) false)))
        (and (is-eq (get archival archive-data) ARCHIVAL-CATALOGING)
             (>= block-height (get preservation-cutoff archive-data)))))

(define-public (establish-archive (endowment-required uint) (collection-volumes uint) (preservation-window uint))
    (begin
        (asserts! (is-valid-endowment endowment-required) ERR_INVALID_ENDOWMENT)
        (asserts! (is-valid-volumes collection-volumes) ERR_INVALID_VOLUMES)
        (asserts! (is-valid-preservation-window preservation-window) ERR_INVALID_PRESERVATION_WINDOW)
        (let ((id (var-get archive-counter)))
            (map-set digital-archives id {
                archivist-lead: tx-sender, 
                endowment-required: endowment-required, 
                patronage-accumulated: u0, 
                collection-volumes: collection-volumes, 
                volumes-digitized: u0,
                archival: ARCHIVAL-CATALOGING,
                corrupted: false,
                preservation-cutoff: (+ block-height preservation-window)
            })
            (var-set archive-counter (+ id u1))
            (ok id)
        )
    )
)

(define-public (extend-patronage (archive-id uint) (patronage uint))
    (begin
        (asserts! (is-valid-archive-id archive-id) ERR_INVALID_ARCHIVE_ID)
        (asserts! (> patronage u0) ERR_INVALID_PATRONAGE)
        (asserts! (is-cataloging archive-id) ERR_INVALID_ARCHIVAL)
        (asserts! (not (is-outdated archive-id)) ERR_ARCHIVE_OUTDATED)
        (let ((archive (unwrap! (map-get? digital-archives archive-id) ERR_ARCHIVE_NOT_FOUND)))
            (let ((patronage-accumulated (get patronage-accumulated archive)))
                (if (< patronage-accumulated (get endowment-required archive))
                    (let ((new-patronage (+ patronage-accumulated patronage)))
                        (begin
                            (try! (stx-transfer? patronage tx-sender (get archivist-lead archive)))
                            (map-set digital-archives archive-id (merge archive {patronage-accumulated: new-patronage}))
                            (map-set patron-contributions {archive-id: archive-id, patron: tx-sender} patronage)
                            (ok true)
                        ))
                    (ok false)
                )
            )
        )
    )
)

(define-public (digitize-volume (archive-id uint))
    (begin
        (asserts! (is-valid-archive-id archive-id) ERR_INVALID_ARCHIVE_ID)
        (asserts! (is-cataloging archive-id) ERR_INVALID_ARCHIVAL)
        (asserts! (not (is-outdated archive-id)) ERR_ARCHIVE_OUTDATED)
        (let ((archive (unwrap! (map-get? digital-archives archive-id) ERR_ARCHIVE_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get archivist-lead archive)) ERR_NOT_ARCHIVIST_LEAD)
            (let ((volumes-digitized (get volumes-digitized archive))
                  (collection-volumes (get collection-volumes archive)))
                (if (< volumes-digitized collection-volumes)
                    (let ((new-volumes-digitized (+ volumes-digitized u1)))
                        (map-set digital-archives archive-id 
                            (merge archive {
                                volumes-digitized: new-volumes-digitized,
                                archival: (if (is-eq new-volumes-digitized collection-volumes) 
                                            ARCHIVAL-PRESERVED 
                                            ARCHIVAL-CATALOGING)
                            }))
                        (ok true))
                    ERR_VOLUMES_INCOMPLETE
                )
            )
        )
    )
)

(define-public (unlock-preservation-endowment (archive-id uint))
    (begin
        (asserts! (is-valid-archive-id archive-id) ERR_INVALID_ARCHIVE_ID)
        (asserts! (not (is-outdated archive-id)) ERR_ARCHIVE_OUTDATED)
        (let ((archive (unwrap! (map-get? digital-archives archive-id) ERR_ARCHIVE_NOT_FOUND)))
            (asserts! (is-eq tx-sender (get archivist-lead archive)) ERR_NOT_ARCHIVIST_LEAD)
            (asserts! (is-eq (get archival archive) ARCHIVAL-PRESERVED) ERR_VOLUMES_INCOMPLETE)
            (let ((volumes-digitized (get volumes-digitized archive))
                  (endowment-required (get endowment-required archive))
                  (patronage-accumulated (get patronage-accumulated archive)))
                (if (>= patronage-accumulated endowment-required)
                    (begin
                        (try! (stx-transfer? 
                            (* (/ volumes-digitized (get collection-volumes archive)) patronage-accumulated) 
                            (get archivist-lead archive) 
                            tx-sender))
                        (ok true))
                    (ok false)
                )
            )
        )
    )
)

(define-private (execute-patron-reimbursement (archive-id uint))
    (let ((archive (unwrap! (map-get? digital-archives archive-id) ERR_ARCHIVE_NOT_FOUND)))
        (if (or (< (get volumes-digitized archive) (get collection-volumes archive))
                (is-outdated archive-id))
            (let ((patronage (unwrap! (map-get? patron-contributions {archive-id: archive-id, patron: tx-sender}) ERR_ARCHIVE_CORRUPTED)))
                (begin
                    (try! (stx-transfer? patronage (get archivist-lead archive) tx-sender))
                    (map-set digital-archives archive-id 
                        (merge archive {
                            archival: ARCHIVAL-CORRUPTED,
                            corrupted: true
                        }))
                    (ok true))
            )
            (ok false)
        )
    )
)

(define-public (withdraw-patronage (archive-id uint))
    (begin
        (asserts! (is-valid-archive-id archive-id) ERR_INVALID_ARCHIVE_ID)
        (let ((archive (unwrap! (map-get? digital-archives archive-id) ERR_ARCHIVE_NOT_FOUND)))
            (if (is-eq (get archival archive) ARCHIVAL-CATALOGING)
                (execute-patron-reimbursement archive-id)
                ERR_INVALID_ARCHIVAL
            )
        )
    )
)