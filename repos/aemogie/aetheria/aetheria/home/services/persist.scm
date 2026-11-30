(define-module (aetheria home services persist)
  #:use-module ((gnu services) #:select (service-type
                                          service-type-extensions
                                          service-extension-target
                                          remove-service-extensions
                                          for-home
                                          etc-service-type))
  #:use-module ((gnu services base) #:select (file-system-service-type))
  #:use-module ((gnu home services) #:select (system->home-service-type
                                              define-service-type-mapping))
  #:use-module ((aetheria services persist) #:select (persist-service-type
                                                      persist-configuration
                                                      persist-configuration-defaults))
  #:re-export (persist-configuration
               persist-configuration-defaults)
  #:export (home-persist-service-type))


(define home-persist-service-type
  (system->home-service-type
   (remove-service-extensions persist-service-type (list file-system-service-type etc-service-type))))

(define-service-type-mapping
  persist-service-type => home-persist-service-type)
