
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |http
  :entries $ {}
    :default $ {} (:description |) (:init-fn 'http.test/main!) (:mode :native) (:reload-fn 'http.test/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ []
      :type-slots $ {}
    :server $ {} (:description |) (:init-fn 'http.test/demo-server!) (:mode :native) (:reload-fn 'http.test/reload!) (:target :native)
      :feature-policy $ {}
      :modules $ []
      :type-slots $ {}
  :files $ {}
    'http.core $ %{} 'FileEntry
      :defs $ {}
        'HeaderName $ %{} 'CodeEntry
          :doc "|Response header names accepted by the native binding."
          :code $ quote $ defunion HeaderName Tag String
          :examples $ []
          :schema $ quote UnionDef
        'Request $ %{} 'CodeEntry
          :doc "|Checked request fields produced by the native HTTP binding."
          :code $ quote $ defstruct Request (:method Tag) (:url String) (:path String) (:querystring String)
            :query $ Map Tag String
            :headers $ Map Tag String
            :secure Bool
            :body-length $ Option Number
            :remote-addr $ Option String
            :body $ Option String
          :examples $ []
          :schema $ quote StructDef
        'Response $ %{} 'CodeEntry
          :doc "|A typed response encoded to the existing native response map."
          :code $ quote $ defstruct Response (:code Number)
            :headers $ Map http.core/HeaderName String
            :body String
          :examples $ []
          :schema $ quote StructDef
        'ResponseWireValue $ %{} 'CodeEntry
          :doc "|Values emitted to the native binding by the typed response adapter."
          :code $ quote $ defunion ResponseWireValue Number String (Map http.core/HeaderName String)
          :examples $ []
          :schema $ quote UnionDef
        'ServerOptionValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion ServerOptionValue Number String
          :examples $ []
          :schema $ quote UnionDef
        'decode-request $ %{} 'CodeEntry
          :doc "|Normalize nullable native fields before the checked request conversion."
          :code $ quote $ defn decode-request (raw)
            let
                length $ .and-then (get raw :body-length)
                  fn (v)
                    if (nil? v) None $ Some v
                address $ .and-then (get raw :remote-addr)
                  fn (v)
                    if (nil? v) None $ Some v
                normalized $ if (.none? length) (dissoc raw :body-length) raw
              decode-map-as
                if (.none? address) (dissoc normalized :remote-addr) normalized
                , http.core/Request
          :examples $ []
          :schema $ quote $ Fn (Map Tag V) (-> Request) (:generics V) (:open :decode)
        'native-smoke $ %{} 'CodeEntry
          :doc "|Internal native ABI smoke probe used by this module test entry. It loads the HTTP dylib and returns a stable token."
          :code $ quote $ defn native-smoke ()
            let
                value $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_http) |smoke_ping
              match (try-decode-map-as value String)
                (:ok text) text
                _ $ raise "|HTTP native smoke expected a String"
          :examples $ []
          :schema $ quote $ Fn (-> String)
        'serve-http! $ %{} 'CodeEntry
          :doc "|Starts a cancellable native HTTP server. Pass Option :none for defaults or Option :some with a Tag-keyed configuration map. The request and response maps cross the native FFI boundary. Cancel the returned FfiTask with .cancel! or .cancel-with!."
          :code $ quote $ defn serve-http! (options f)
            ffi:task $ &call-dylib-edn-fn (get-dylib-path |/dylibs/libcalcit_http) |serve_http
              .unwrap-or options $ {}
              fn (request response!)
                fn-type $ Fn Dynamic NativeAsyncCapability $ -> Unit
                let
                    response $ ffi:response response!
                  response.resolve! $ f $ decode-map-as request (Map Tag Dynamic)
          :examples $ [] $ quote
            serve-http!
              Some $ decode-map-as
                {} (:port 4000) (:host |0.0.0.0) (:response-timeout-ms 30000)
                Map Tag http.core/ServerOptionValue
              fn (req)
                {} (:code 200)
                  :headers $ {} $ :content-type |application/json
                  :body |ok
          :schema $ quote $ Fn
            Option $ Map Tag ServerOptionValue
            Fn (Map Tag Dynamic)
              -> $ Map Tag V
            -> FfiTask
            :generics V
            :open :host
        'serve-http-typed! $ %{} 'CodeEntry
          :doc "|Serve checked Request values and send Response values with the same native ABI and cancellation semantics as serve-http!."
          :code $ quote $ defn serve-http-typed! (options handler)
            serve-http! options $ fn (raw)
              fn-type $ Fn (Map Tag Dynamic)
                -> $ Map Tag ResponseWireValue
              let
                  response $ handler $ decode-request raw
                assert-type
                  {}
                    :code $ :code response
                    :headers $ :headers response
                    :body $ :body response
                  Map Tag ResponseWireValue
          :examples $ []
          :schema $ quote $ Fn
            Option $ Map Tag ServerOptionValue
            Fn Request $ -> Response
            -> FfiTask
            :features :js-ffi
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns http.core
          :require
            http.$meta :refer $ calcit-dirname
            http.util :refer $ get-dylib-path
    'http.router $ %{} 'FileEntry
      :defs $ {}
        'RouteMatch $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct RouteMatch (:pattern String)
            :params $ Map String String
            :wildcard $ Option String
          :examples $ []
          :schema $ quote StructDef
        'ascii-lowercase $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn ascii-lowercase (s)
            fn-type $ Fn String $ -> String
            let
                total $ &str:count s
              loop
                  idx 0
                  acc |
                if (>= idx total) acc $ let
                    ch $ &str:slice s idx $ &+ idx 1
                    code $ get-char-code ch
                    out $ if
                      and (>= code 65) (<= code 90)
                      char-from-code $ &+ code 32
                      , ch
                  recur (&+ idx 1) (&str:concat acc out)
          :examples $ []
        'cors-headers $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn cors-headers (allow-origin allow-methods allow-headers)
            fn-type $ Fn String String String $ -> (List HttpHeader)
            [] (HttpHeader :name |access-control-allow-origin :value allow-origin) (HttpHeader :name |access-control-allow-methods :value allow-methods) (HttpHeader :name |access-control-allow-headers :value allow-headers)
          :examples $ []
        'error-response $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn error-response (status message)
            fn-type $ Fn Number String $ -> HttpResponse
            text-response status message
          :examples $ []
        'get-header $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-header (headers name)
            fn-type $ Fn (List HttpHeader) String $ -> (Option String)
            let
                target $ ascii-lowercase name
                total $ &list:count headers
              loop
                  idx 0
                if (>= idx total) None $ let
                    h $ &list:nth headers idx
                  if
                    =
                      ascii-lowercase $ :name h
                      , target
                    Some $ :value h
                    recur $ &+ idx 1
          :examples $ []
          :tests $ [] $ %{} 'TestEntry (:name |case-insensitive-lookup-and-set)
            :code $ quote $ let
                headers $ [] (HttpHeader :name |Content-Type :value |application/json) (HttpHeader :name |X-Request-Id :value |req-123)
                updated $ set-header (set-header headers |CONTENT-TYPE |text/plain) |Cache-Control |no-cache
              assert= (get-header headers |content-type) (Some |application/json)
              assert= (get-header headers |x-request-id) (Some |req-123)
              assert= (get-header headers |authorization) None
              assert= (get-header updated |content-type) (Some |text/plain)
              assert= (get-header updated |cache-control) (Some |no-cache)
              assert= (&list:count updated) 3
        'json-response $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn json-response (status body)
            fn-type $ Fn Number String $ -> HttpResponse
            let
                headers $ [] $ HttpHeader :name |content-type :value "|application/json; charset=utf-8"
              HttpResponse :status status :headers headers :body $ HttpBody :text body
          :examples $ []
          :tests $ [] $ %{} 'TestEntry (:name |builds-typed-responses-and-cors)
            :code $ quote $ let
                txt $ text-response 200 |ok
                jsn $ with-headers (json-response 201 "|{\"ok\":true}") (cors-headers |* "|GET, POST" |content-type)
                err $ error-response 404 "|Not Found"
              assert= (:status txt) 200
              assert=
                get-header (:headers txt) |content-type
                Some "|text/plain; charset=utf-8"
              assert= (:body txt) (HttpBody :text |ok)
              assert= (:status jsn) 201
              assert=
                get-header (:headers jsn) |content-type
                Some "|application/json; charset=utf-8"
              assert=
                get-header (:headers jsn) |access-control-allow-origin
                Some |*
              assert= (:status err) 404
              assert= (:body err) (HttpBody :text "|Not Found")
        'match-route $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn match-route (pattern raw-path)
            fn-type $ Fn String String $ -> (Option RouteMatch)
            let
                pat-segs $ split-path-segments pattern
                path-segs $ split-path-segments raw-path
                pat-len $ &list:count pat-segs
                path-len $ &list:count path-segs
                init-params $ assert-type ({}) (Map String String)
              loop
                  idx 0
                  params init-params
                if (>= idx pat-len)
                  if (= idx path-len)
                    Some $ RouteMatch :pattern pattern :params params :wildcard None
                    , None
                  let
                      pseg $ &list:nth pat-segs idx
                    cond
                        starts-with? pseg |*
                        if
                          = (&+ idx 1) pat-len
                          let
                              rem-segs $ slice path-segs idx None
                              joined $ join-string rem-segs |/
                              wname $ &str:slice pseg 1 $ &str:count pseg
                              next-params $ if (&str:empty? wname) params $ assoc params wname (percent-decode joined)
                            Some $ RouteMatch :pattern pattern :params next-params :wildcard $ Some joined
                          , None
                      (>= idx path-len) None
                      (and (starts-with? pseg |:) (> (&str:count pseg) 1))
                        let
                            pname $ &str:slice pseg 1 $ &str:count pseg
                            pval $ percent-decode $ &list:nth path-segs idx
                          recur (&+ idx 1) (assoc params pname pval)
                      (= pseg (&list:nth path-segs idx))
                        recur (&+ idx 1) params
                      true None
          :examples $ []
          :tests $ [] $ %{} 'TestEntry (:name |path-params-and-wildcard)
            :code $ quote $ do
              match (match-route |/users/:id/posts/:post-id |/users/42/posts/hello%20world?draft=1)
                (:some m)
                  do
                    assert= (:pattern m) |/users/:id/posts/:post-id
                    assert= (:params m)
                      {} (|id |42) (|post-id "|hello world")
                    assert= (:wildcard m) None
                (:none) (raise "|expected route match")
              match (match-route |/files/*filepath |/files/assets/img/logo.png)
                (:some m)
                  do
                    assert= (:wildcard m) (Some |assets/img/logo.png)
                    assert= (:params m)
                      {} $ |filepath |assets/img/logo.png
                (:none) (raise "|expected wildcard match")
              assert= (match-route |/users/:id |/users/42/extra) None
              assert= (match-route |/ |/)
                Some $ RouteMatch :pattern |/ :params
                  assert-type ({}) (Map String String)
                  , :wildcard None
        'set-header $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn set-header (headers name value)
            fn-type $ Fn (List HttpHeader) String String $ -> (List HttpHeader)
            let
                target $ ascii-lowercase name
                total $ &list:count headers
                init-acc $ assert-type ([]) (List HttpHeader)
                replacement $ HttpHeader :name target :value value
              loop
                  idx 0
                  acc init-acc
                  replaced false
                if (>= idx total)
                  if replaced acc $ append acc replacement
                  let
                      h $ &list:nth headers idx
                    if
                      =
                        ascii-lowercase $ :name h
                        , target
                      if replaced
                        recur (&+ idx 1) acc true
                        recur (&+ idx 1) (append acc replacement) true
                      recur (&+ idx 1) (append acc h) replaced
          :examples $ []
        'split-path-segments $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn split-path-segments (raw-path)
            fn-type $ Fn String $ -> (List String)
            let
                pq $ split-path-query raw-path
                parts $ split (:path pq) |/
                init-acc $ assert-type ([]) (List String)
              foldl parts init-acc $ fn (acc seg)
                if (&str:empty? seg) acc $ append acc seg
          :examples $ []
        'text-response $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn text-response (status body)
            fn-type $ Fn Number String $ -> HttpResponse
            let
                headers $ [] $ HttpHeader :name |content-type :value "|text/plain; charset=utf-8"
              HttpResponse :status status :headers headers :body $ HttpBody :text body
          :examples $ []
        'with-headers $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn with-headers (resp extra-headers)
            fn-type $ Fn HttpResponse (List HttpHeader) (-> HttpResponse)
            let
                merged $ foldl extra-headers (:headers resp)
                  fn (acc h)
                    set-header acc (:name h) (:value h)
              HttpResponse :status (:status resp) :headers merged :body $ :body resp
          :examples $ []
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns http.router
          :require $ http.url :refer $ split-path-query percent-decode
    'http.test $ %{} 'FileEntry
      :defs $ {}
        'EchoResponseValue $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defunion EchoResponseValue Tag Number String (Map Tag String)
          :examples $ []
          :schema $ quote UnionDef
        'demo-server! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn demo-server! ()
            serve-http!
              Some $ decode-map-as
                {} (:port 4000) (:host |0.0.0.0) (:response-timeout-ms 30000)
                Map Tag http.core/ServerOptionValue
              , on-request
          :examples $ []
          :schema $ quote $ Fn (-> FfiTask)
        'main! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn main! () (run-tests)
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'mid-call $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn mid-call () (println "|Calling internal function") &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'on-request $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn on-request (req) (; println "|Handling request:" req) (; mid-call)
            assert-type
              {} (:status :ok) (:code 200)
                :headers $ {} $ :content-type |application/json
                :body $ format-cirru-edn req
              Map Tag EchoResponseValue
          :examples $ []
          :schema $ quote $ Fn (Map Tag V)
            -> $ Map Tag EchoResponseValue
            :generics V
            :features :js-ffi
        'reload! $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn reload! () (println |Reload) &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'run-tests $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn run-tests () (println "|%%%% test for lib") (println calcit-filename calcit-dirname)
            assert |native-smoke-must-match $ = |calcit-http-native-ok $ native-smoke
            println "|No tests..."
            , &unit
          :examples $ []
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns http.test
          :require
            http.core :refer $ serve-http! native-smoke
            http.$meta :refer $ calcit-dirname calcit-filename
    'http.url $ %{} 'FileEntry
      :defs $ {}
        'PathQuery $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defstruct PathQuery (:path String) (:query String)
          :examples $ []
          :schema $ quote StructDef
        'encode-byte $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn encode-byte (b)
            fn-type $ Fn Number $ -> String
            let
                hi $ bit-and (bit-shr b 4) 15
                lo $ bit-and b 15
              &str:concat
                &str:concat |% $ hex-nibble hi
                hex-nibble lo
          :examples $ []
        'encode-query $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn encode-query (params)
            fn-type $ Fn (Map String String) (-> String)
            let
                entries $ map-entries params
                init-parts $ assert-type ([]) (List String)
                parts $ foldl entries init-parts $ fn (acc entry)
                  let
                      k $ percent-encode $ :key entry
                      v $ percent-encode $ :value entry
                    append acc $ &str:concat (&str:concat k |=) v
              join-string parts |&
          :examples $ []
        'hex-digit-value $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn hex-digit-value (ch)
            fn-type $ Fn String $ -> (Option Number)
            let
                code $ get-char-code ch
              cond
                  and (>= code 48) (<= code 57)
                  Some $ &- code 48
                (and (>= code 65) (<= code 70))
                  Some $ &- code 55
                (and (>= code 97) (<= code 102))
                  Some $ &- code 87
                true None
          :examples $ []
        'hex-nibble $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn hex-nibble (n)
            fn-type $ Fn Number $ -> String
            let
                digits |0123456789ABCDEF
              &str:slice digits n $ &+ n 1
          :examples $ []
        'is-unreserved-code? $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn is-unreserved-code? (code)
            fn-type $ Fn Number $ -> Bool
            cond
                and (>= code 65) (<= code 90)
                , true
              (and (>= code 97) (<= code 122))
                , true
              (and (>= code 48) (<= code 57))
                , true
              (= code 45) true
              (= code 95) true
              (= code 46) true
              (= code 126) true
              true false
          :examples $ []
        'parse-percent-byte $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn parse-percent-byte (s idx total)
            fn-type $ Fn String Number Number $ -> (Option Number)
            if
              < (&+ idx 2) total
              if
                =
                  &str:slice s idx $ &+ idx 1
                  , |%
                let
                    hi $ hex-digit-value $ &str:slice s (&+ idx 1) (&+ idx 2)
                    lo $ hex-digit-value $ &str:slice s (&+ idx 2) (&+ idx 3)
                  match hi
                    (:some h)
                      match lo
                        (:some l)
                          Some $ &+ (&* h 16) l
                        (:none) None
                    (:none) None
                , None
              , None
          :examples $ []
        'parse-query $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn parse-query (qs)
            fn-type $ Fn String $ -> (Map String String)
            let
                trimmed $ if (starts-with? qs |?)
                  &str:slice qs 1 $ &str:count qs
                  , qs
                init-map $ assert-type ({}) (Map String String)
              if (&str:empty? trimmed) init-map $ let
                  parts $ split trimmed |&
                foldl parts init-map $ fn (acc part)
                  if (&str:empty? part) acc $ match (split-once part |=)
                    (:some pair)
                      let
                          k $ percent-decode $ &list:nth pair 0
                          v $ percent-decode $ &list:nth pair 1
                        assoc acc k v
                    (:none)
                      assoc acc (percent-decode part) |
          :examples $ []
          :tests $ [] $ %{} 'TestEntry (:name |parses-and-encodes-query)
            :code $ quote $ let
                parsed $ parse-query |?q=hello+world&tag=a%2Fb&empty
                encoded $ encode-query $ {} (|name "|Ada Lovelace")
              assert= parsed $ {} (|q "|hello world") (|tag |a/b) (|empty |)
              assert= encoded |name=Ada%20Lovelace
              assert= (parse-query encoded)
                {} $ |name "|Ada Lovelace"
        'percent-decode $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn percent-decode (s)
            fn-type $ Fn String $ -> String
            let
                total $ &str:count s
              loop
                  idx 0
                  acc |
                if (>= idx total) acc $ let
                    ch $ &str:slice s idx $ &+ idx 1
                  cond
                      = ch |+
                      recur (&+ idx 1) (&str:concat acc "| ")
                    (= ch |%)
                      match (parse-percent-byte s idx total)
                        (:none)
                          recur (&+ idx 1) (&str:concat acc ch)
                        (:some b1)
                          cond
                              < b1 128
                              recur (&+ idx 3)
                                &str:concat acc $ char-from-code b1
                            (and (>= b1 192) (<= b1 223))
                              match
                                parse-percent-byte s (&+ idx 3) total
                                (:some b2)
                                  let
                                      cp $ bit-or
                                        bit-shl (bit-and b1 31) 6
                                        bit-and b2 63
                                    recur (&+ idx 6)
                                      &str:concat acc $ char-from-code cp
                                (:none)
                                  recur (&+ idx 1) (&str:concat acc ch)
                            (and (>= b1 224) (<= b1 239))
                              match
                                parse-percent-byte s (&+ idx 3) total
                                (:some b2)
                                  match
                                    parse-percent-byte s (&+ idx 6) total
                                    (:some b3)
                                      let
                                          cp $ bit-or
                                            bit-or
                                              bit-shl (bit-and b1 15) 12
                                              bit-shl (bit-and b2 63) 6
                                            bit-and b3 63
                                        recur (&+ idx 9)
                                          &str:concat acc $ char-from-code cp
                                    (:none)
                                      recur (&+ idx 1) (&str:concat acc ch)
                                (:none)
                                  recur (&+ idx 1) (&str:concat acc ch)
                            (and (>= b1 240) (<= b1 247))
                              match
                                parse-percent-byte s (&+ idx 3) total
                                (:some b2)
                                  match
                                    parse-percent-byte s (&+ idx 6) total
                                    (:some b3)
                                      match
                                        parse-percent-byte s (&+ idx 9) total
                                        (:some b4)
                                          let
                                              hi $ bit-or
                                                bit-shl (bit-and b1 7) 18
                                                bit-shl (bit-and b2 63) 12
                                              lo $ bit-or
                                                bit-shl (bit-and b3 63) 6
                                                bit-and b4 63
                                            recur (&+ idx 12)
                                              &str:concat acc $ char-from-code $ bit-or hi lo
                                        (:none)
                                          recur (&+ idx 1) (&str:concat acc ch)
                                    (:none)
                                      recur (&+ idx 1) (&str:concat acc ch)
                                (:none)
                                  recur (&+ idx 1) (&str:concat acc ch)
                            true $ recur (&+ idx 1) (&str:concat acc ch)
                    true $ recur (&+ idx 1) (&str:concat acc ch)
          :examples $ []
          :tests $ [] $ %{} 'TestEntry (:name |decodes-ascii-plus-and-utf8)
            :code $ quote $ do
              assert= (percent-decode |hello+world%21) "|hello world!"
              assert= (percent-decode |a%2Fb%3Dc) |a/b=c
              assert= (percent-decode |%E4%B8%AD%E6%96%87) "|中文"
        'percent-encode $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn percent-encode (s)
            fn-type $ Fn String $ -> String
            let
                total $ &str:count s
              loop
                  idx 0
                  acc |
                if (>= idx total) acc $ let
                    ch $ &str:slice s idx $ &+ idx 1
                    code $ get-char-code ch
                    encoded $ cond
                        is-unreserved-code? code
                        , ch
                      (< code 128) (encode-byte code)
                      (< code 2048)
                        let
                            b1 $ bit-or 192 $ bit-shr code 6
                            b2 $ bit-or 128 $ bit-and code 63
                          &str:concat (encode-byte b1) (encode-byte b2)
                      (< code 65536)
                        let
                            b1 $ bit-or 224 $ bit-shr code 12
                            b2 $ bit-or 128 $ bit-and (bit-shr code 6) 63
                            b3 $ bit-or 128 $ bit-and code 63
                          &str:concat
                            &str:concat (encode-byte b1) (encode-byte b2)
                            encode-byte b3
                      true $ let
                          b1 $ bit-or 240 $ bit-shr code 18
                          b2 $ bit-or 128 $ bit-and (bit-shr code 12) 63
                          b3 $ bit-or 128 $ bit-and (bit-shr code 6) 63
                          b4 $ bit-or 128 $ bit-and code 63
                        &str:concat
                          &str:concat (encode-byte b1) (encode-byte b2)
                          &str:concat (encode-byte b3) (encode-byte b4)
                  recur (&+ idx 1) (&str:concat acc encoded)
          :examples $ []
        'split-path-query $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn split-path-query (raw-url)
            fn-type $ Fn String $ -> PathQuery
            let
                without-hash $ match (split-once raw-url |#)
                  (:some pair) (&list:nth pair 0)
                  (:none) raw-url
              match (split-once without-hash |?)
                (:some pair)
                  PathQuery :path (&list:nth pair 0) :query $ &list:nth pair 1
                (:none) (PathQuery :path without-hash :query |)
          :examples $ []
          :tests $ [] $ %{} 'TestEntry (:name |splits-path-query-and-fragment)
            :code $ quote $ do
              assert= (split-path-query |/users?page=2&sort=asc) (PathQuery :path |/users :query |page=2&sort=asc)
              assert= (split-path-query |/users?q=1#top) (PathQuery :path |/users :query |q=1)
              assert= (split-path-query |/health) (PathQuery :path |/health :query |)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns http.url
    'http.util $ %{} 'FileEntry
      :defs $ {}
        'get-dylib-ext $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defmacro get-dylib-ext ()
            match (&get-os) (:macos |.dylib) (:windows |.dll) (_ |.so)
          :examples $ []
          :schema $ quote $ Macro
            -> $ Expr String
            :capabilities :platform-read
        'get-dylib-path $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn get-dylib-path (p)
            str (or-current-path calcit-dirname) p $ get-dylib-ext
          :examples $ []
          :schema $ quote $ Fn String (-> String)
        'or-current-path $ %{} 'CodeEntry (:doc |)
          :code $ quote $ defn or-current-path (p)
            if (blank? p) |. p
          :examples $ []
          :schema $ quote $ Fn String (-> String)
      :ns $ %{} 'NsEntry (:doc |)
        :code $ quote $ ns http.util
          :require $ http.$meta :refer $ calcit-dirname calcit-filename
