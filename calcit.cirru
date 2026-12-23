
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |http
  :entries $ {}
    :default $ {} (:init-fn 'http.test/main!) (:mode :native) (:reload-fn 'http.test/reload!) (:target :native)
      :modules $ []
    :server $ {} (:init-fn 'http.test/demo-server!) (:mode :native) (:reload-fn 'http.test/reload!) (:target :native)
      :modules $ []
  :files $ {}
    'http.core $ %{} 'FileEntry
      :defs $ {}
        'HeaderName $ %{} 'CodeEntry
          :doc "|Response header names accepted by the native binding."
          :code $ quote $ defunion HeaderName Tag String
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
          :schema $ quote StructDef
        'Response $ %{} 'CodeEntry
          :doc "|A typed response encoded to the existing native response map."
          :code $ quote $ defstruct Response (:code Number)
            :headers $ Map http.core/HeaderName String
            :body String
          :schema $ quote StructDef
        'ResponseWireValue $ %{} 'CodeEntry
          :doc "|Values emitted to the native binding by the typed response adapter."
          :code $ quote $ defunion ResponseWireValue Number String (Map http.core/HeaderName String)
          :schema $ quote UnionDef
        'ServerOptionValue $ %{} 'CodeEntry
          :code $ quote $ defunion ServerOptionValue Number String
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
          :schema $ quote $ Fn (Map Tag V) (-> Request) (:generics V) (:open :decode)
        'native-smoke $ %{} 'CodeEntry
          :doc "|Internal native ABI smoke probe used by this module test entry. It loads the HTTP dylib and returns a stable token."
          :code $ quote $ defn native-smoke ()
            let
                value $ &call-dylib-edn (get-dylib-path |/dylibs/libcalcit_http) |smoke_ping
              match (try-decode-map-as value String)
                (:ok text) text
                _ $ raise "|HTTP native smoke expected a String"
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
          :schema $ quote $ Fn
            Option $ Map Tag ServerOptionValue
            Fn Request $ -> Response
            -> FfiTask
            :features :js-ffi
      :ns $ %{} 'NsEntry $ :code
        quote $ ns http.core $ :require
          http.$meta :refer $ calcit-dirname
          http.util :refer $ get-dylib-path
    'http.message $ %{} 'FileEntry
      :defs $ {}
        'Route $ %{} 'CodeEntry
          :doc "|Typed HTTP route entry binding an HttpMethod, path pattern, and RouteContext handler."
          :code $ quote $ defstruct Route (:method HttpMethod) (:pattern String)
            :handler $ Fn RouteContext $ -> HttpResponse
          :schema $ quote StructDef
        'RouteContext $ %{} 'CodeEntry
          :doc "|Parsed request context passed to matched HTTP route handlers."
          :code $ quote $ defstruct RouteContext (:request HttpRequest) (:match RouteMatch) (:path String)
            :query $ Map String String
            :headers $ Map String String
          :schema $ quote StructDef
        'bad-request $ %{} 'CodeEntry
          :doc "|Build a 400 Bad Request plain-text HttpResponse."
          :code $ quote $ defn bad-request (message)
            fn-type $ Fn String $ -> HttpResponse
            error-response 400 message
          :schema $ quote $ Fn String (-> HttpResponse)
        'body->edn $ %{} 'CodeEntry
          :doc "|Decode an HttpBody as Cirru EDN into Result<EdnValue, String>."
          :code $ quote $ defn body->edn (body)
            fn-type $ Fn HttpBody $ -> (Result EdnValue String)
            match body
              (:empty) (Result :err "|empty request body")
              (:text s) (edn:parse s)
              (:bytes _) (Result :err "|binary body cannot be decoded as EDN")
          :schema $ quote $ Fn HttpBody
            -> $ Result EdnValue String
          :tests $ [] $ %{} 'TestEntry (:name |decodes-edn-body-and-handles-errors)
            :code $ quote $ do
              match
                body->edn $ HttpBody :text "|{} (:ok true) (:count 3)"
                (:ok val)
                  assert= val $ EdnValue :map $ {}
                      EdnValue :tag |ok
                      EdnValue :bool true
                    (EdnValue :tag |count) (EdnValue :number 3)
                (:err msg) (raise msg)
              match
                body->edn $ HttpBody :empty
                (:ok _) (raise "|expected error for empty EDN body")
                (:err msg) (assert= msg "|empty request body")
              match
                body->edn $ HttpBody :text "|("
                (:ok _) (raise "|expected error for invalid EDN body")
                (:err msg)
                  assert=
                    > (&str:count msg) 0
                    , true
        'body->json $ %{} 'CodeEntry
          :doc "|Decode an HttpBody as RFC 8259 JSON into Result<JsonValue, String>."
          :code $ quote $ defn body->json (body)
            fn-type $ Fn HttpBody $ -> (Result JsonValue String)
            match body
              (:empty) (Result :err "|empty request body")
              (:text s) (json:parse s)
              (:bytes _) (Result :err "|binary body cannot be decoded as JSON")
          :schema $ quote $ Fn HttpBody
            -> $ Result JsonValue String
          :tests $ [] $ %{} 'TestEntry (:name |decodes-json-body-and-handles-errors)
            :code $ quote $ do
              match
                body->json $ HttpBody :text "|{\"ok\":true,\"count\":2}"
                (:ok val)
                  assert= val $ JsonValue :object $ {}
                    |ok $ JsonValue :bool true
                    |count $ JsonValue :number 2
                (:err msg) (raise msg)
              match
                body->json $ HttpBody :empty
                (:ok _) (raise "|expected error for empty JSON body")
                (:err msg) (assert= msg "|empty request body")
              match
                body->json $ HttpBody :text "|{bad json"
                (:ok _) (raise "|expected error for invalid JSON body")
                (:err msg)
                  assert=
                    > (&str:count msg) 0
                    , true
        'body->text $ %{} 'CodeEntry
          :doc "|Extract UTF-8 text from an HttpBody into Result<String, String>."
          :code $ quote $ defn body->text (body)
            fn-type $ Fn HttpBody $ -> (Result String String)
            match body
              (:empty) (Result :ok |)
              (:text s) (Result :ok s)
              (:bytes _) (Result :err "|binary body cannot be decoded as UTF-8 text")
          :schema $ quote $ Fn HttpBody
            -> $ Result String String
          :tests $ [] $ %{} 'TestEntry (:name |decodes-text-and-empty-body)
            :code $ quote $ do
              assert=
                body->text $ HttpBody :empty
                Result :ok |
              assert=
                body->text $ HttpBody :text |hello
                Result :ok |hello
        'created-json $ %{} 'CodeEntry
          :doc "|Build a 201 Created JSON HttpResponse from a JsonValue."
          :code $ quote $ defn created-json (value)
            fn-type $ Fn JsonValue $ -> HttpResponse
            json-response 201 $ json:stringify value
          :schema $ quote $ Fn JsonValue (-> HttpResponse)
        'dispatch-route $ %{} 'CodeEntry
          :doc "|Match an HttpRequest against typed routes and invoke the first matching handler, returning Option<HttpResponse>."
          :code $ quote $ defn dispatch-route (routes req)
            fn-type $ Fn (List Route) HttpRequest $ -> (Option HttpResponse)
            let
                pq $ split-path-query $ :path req
                req-path $ :path pq
                query $ parse-query $ :query pq
                headers $ headers->map $ :headers req
                total $ &list:count routes
              loop
                  idx 0
                if (>= idx total) None $ let
                    route $ &list:nth routes idx
                  if
                    method=? (:method route) (:method req)
                    match
                      match-route (:pattern route) req-path
                      (:some m)
                        let
                            ctx $ RouteContext :request req :match m :path req-path :query query :headers headers
                            handler $ :handler route
                          Some $ handler ctx
                      (:none)
                        recur $ &+ idx 1
                    recur $ &+ idx 1
          :schema $ quote $ Fn (List Route) HttpRequest
            -> $ Option HttpResponse
          :tests $ [] $ %{} 'TestEntry (:name |dispatches-first-matching-route-or-none)
            :code $ quote $ let
                routes $ [] $ Route :method (HttpMethod :get) :pattern |/users/:id :handler
                  fn (ctx)
                    fn-type $ Fn RouteContext $ -> HttpResponse
                    let
                        uid $ match
                          get
                            :params $ :match ctx
                            , |id
                          (:some v) v
                          (:none) |missing
                        lang $ match
                          get (:query ctx) |lang
                          (:some v) v
                          (:none) |en
                        req-id $ match
                          header-get (:headers ctx) |X-Request-Id
                          (:some v) v
                          (:none) |none
                      ok-text $ str uid |: lang |: req-id
                req-headers $ [] $ HttpHeader :name |X-Request-Id :value |r-9
                empty-headers $ assert-type ([]) (List HttpHeader)
                req $ HttpRequest :method (HttpMethod :get) :path |/users/42?lang=zh :headers req-headers :body $ HttpBody :empty
                miss $ HttpRequest :method (HttpMethod :post) :path |/users/42 :headers empty-headers :body $ HttpBody :empty
              match (dispatch-route routes req)
                (:some resp)
                  do
                    assert= (:status resp) 200
                    assert= (:body resp) (HttpBody :text |42:zh:r-9)
                (:none) (raise "|expected route dispatch match")
              assert= (dispatch-route routes miss) None
        'edn-response $ %{} 'CodeEntry
          :doc "|Build an HttpResponse with application/edn content-type and raw EDN text body."
          :code $ quote $ defn edn-response (status body)
            fn-type $ Fn Number String $ -> HttpResponse
            let
                headers $ [] $ HttpHeader :name |content-type :value "|application/edn; charset=utf-8"
              HttpResponse :status status :headers headers :body $ HttpBody :text body
          :schema $ quote $ Fn Number String (-> HttpResponse)
        'handle-routes $ %{} 'CodeEntry
          :doc "|Dispatch an HttpRequest against typed routes with automatic 405 Method Not Allowed and 404 Not Found responses."
          :code $ quote $ defn handle-routes (routes req)
            fn-type $ Fn (List Route) HttpRequest $ -> HttpResponse
            let
                pq $ split-path-query $ :path req
                req-path $ :path pq
                query $ parse-query $ :query pq
                headers $ headers->map $ :headers req
                total $ &list:count routes
                init-allowed $ assert-type ([]) (List String)
              loop
                  idx 0
                  allowed init-allowed
                if (>= idx total)
                  if (&list:empty? allowed) (not-found "|Not Found") (method-not-allowed allowed)
                  let
                      route $ &list:nth routes idx
                    match
                      match-route (:pattern route) req-path
                      (:some m)
                        if
                          method=? (:method route) (:method req)
                          let
                              ctx $ RouteContext :request req :match m :path req-path :query query :headers headers
                              handler $ :handler route
                            handler ctx
                          let
                              mname $ method->string $ :method route
                              next-allowed $ if (includes? allowed mname) allowed $ append allowed mname
                            recur (&+ idx 1) next-allowed
                      (:none)
                        recur (&+ idx 1) allowed
          :schema $ quote $ Fn (List Route) HttpRequest (-> HttpResponse)
          :tests $ [] $ %{} 'TestEntry (:name |handles-match-405-and-404)
            :code $ quote $ let
                routes $ []
                  Route :method (HttpMethod :get) :pattern |/items/:id :handler $ fn (ctx)
                    fn-type $ Fn RouteContext $ -> HttpResponse
                    let
                        id $ match
                          get
                            :params $ :match ctx
                            , |id
                          (:some v) v
                          (:none) |
                      ok-json $ JsonValue :object $ {}
                        |id $ JsonValue :string id
                  Route :method (HttpMethod :post) :pattern |/items/:id :handler $ fn (ctx)
                    fn-type $ Fn RouteContext $ -> HttpResponse
                    match
                      body->json $ :body $ :request ctx
                      (:ok payload) (created-json payload)
                      (:err msg) (bad-request msg)
                  Route :method (HttpMethod :get) :pattern |/items/:id :handler $ fn (ctx)
                    fn-type $ Fn RouteContext $ -> HttpResponse
                    ok-text |duplicate-ignored
                empty-headers $ assert-type ([]) (List HttpHeader)
                get-resp $ handle-routes routes $ HttpRequest :method (HttpMethod :get) :path |/items/7 :headers empty-headers :body (HttpBody :empty)
                post-resp $ handle-routes routes $ HttpRequest :method (HttpMethod :post) :path |/items/7 :headers empty-headers :body (HttpBody :text "|{\"saved\":true}")
                bad-post-resp $ handle-routes routes $ HttpRequest :method (HttpMethod :post) :path |/items/7 :headers empty-headers :body (HttpBody :empty)
                mna-resp $ handle-routes routes $ HttpRequest :method (HttpMethod :delete) :path |/items/7 :headers empty-headers :body (HttpBody :empty)
                nf-resp $ handle-routes routes $ HttpRequest :method (HttpMethod :get) :path |/missing :headers empty-headers :body (HttpBody :empty)
              assert= (:status get-resp) 200
              assert= (:body get-resp) (HttpBody :text "|{\"id\":\"7\"}")
              assert= (:status post-resp) 201
              assert= (:body post-resp) (HttpBody :text "|{\"saved\":true}")
              assert= (:status bad-post-resp) 400
              assert= (:status mna-resp) 405
              assert=
                header-get
                  headers->map $ :headers mna-resp
                  , |allow
                Some "|GET, POST"
              assert= (:status nf-resp) 404
              assert= (:body nf-resp) (HttpBody :text "|Not Found")
        'header-get $ %{} 'CodeEntry
          :doc "|Look up a header value case-insensitively in Map<String, String>."
          :code $ quote $ defn header-get (headers name)
            fn-type $ Fn (Map String String) String $ -> (Option String)
            let
                target $ ascii-lowercase name
                init $ assert-type None $ Option String
              &map:fold-kv headers init $ fn (acc k v)
                fn-type $ Fn (Option String) String String $ -> (Option String)
                match acc
                  (:some _) acc
                  (:none)
                    if
                      = (ascii-lowercase k) target
                      Some v
                      , None
          :schema $ quote $ Fn (Map String String) String
            -> $ Option String
          :tests $ [] $ %{} 'TestEntry (:name |case-insensitive-map-header-ops)
            :code $ quote $ let
                base $ {} (|Content-Type |application/json) (|X-Request-Id |req-1)
                updated $ header-set base |CONTENT-TYPE |text/plain
                removed $ header-remove updated |x-request-id
                merged $ headers-merge base $ {} (|content-type |application/edn) (|Cache-Control |no-cache)
              assert= (header-get base |content-type) (Some |application/json)
              assert= (header-has? base |X-REQUEST-ID) true
              assert= (header-has? base |authorization) false
              assert= (header-get updated |content-type) (Some |text/plain)
              assert= (&map:count updated) 2
              assert= (header-has? removed |x-request-id) false
              assert= (&map:count removed) 1
              assert= (header-get merged |content-type) (Some |application/edn)
              assert= (header-get merged |x-request-id) (Some |req-1)
              assert= (header-get merged |cache-control) (Some |no-cache)
              assert= (&map:count merged) 3
        'header-has? $ %{} 'CodeEntry
          :doc "|Return true if a header exists case-insensitively in Map<String, String>."
          :code $ quote $ defn header-has? (headers name)
            fn-type $ Fn (Map String String) String $ -> Bool
            match (header-get headers name)
              (:some _) true
              (:none) false
          :schema $ quote $ Fn (Map String String) String (-> Bool)
        'header-remove $ %{} 'CodeEntry
          :doc "|Remove any header matching name case-insensitively from Map<String, String>."
          :code $ quote $ defn header-remove (headers name)
            fn-type $ Fn (Map String String) String $ -> (Map String String)
            let
                target $ ascii-lowercase name
                init $ assert-type ({}) (Map String String)
              &map:fold-kv headers init $ fn (acc k v)
                fn-type $ Fn (Map String String) String String $ -> (Map String String)
                if
                  = (ascii-lowercase k) target
                  , acc $ assoc acc k v
          :schema $ quote $ Fn (Map String String) String
            -> $ Map String String
        'header-set $ %{} 'CodeEntry
          :doc "|Set a header case-insensitively in Map<String, String> using its lowercase canonical name."
          :code $ quote $ defn header-set (headers name value)
            fn-type $ Fn (Map String String) String String $ -> (Map String String)
            let
                cleaned $ header-remove headers name
              assoc cleaned (ascii-lowercase name) value
          :schema $ quote $ Fn (Map String String) String String
            -> $ Map String String
        'headers->map $ %{} 'CodeEntry
          :doc "|Convert List<HttpHeader> into a case-normalized lowercase Map<String, String>."
          :code $ quote $ defn headers->map (headers)
            fn-type $ Fn (List HttpHeader)
              -> $ Map String String
            let
                init $ assert-type ({}) (Map String String)
              foldl headers init $ fn (acc h)
                fn-type $ Fn (Map String String) HttpHeader $ -> (Map String String)
                header-set acc (:name h) (:value h)
          :schema $ quote $ Fn (List HttpHeader)
            -> $ Map String String
          :tests $ [] $ %{} 'TestEntry (:name |roundtrips-headers-list-and-map)
            :code $ quote $ let
                hs $ [] (HttpHeader :name |Content-Type :value |text/plain) (HttpHeader :name |X-Trace :value |abc)
                m $ headers->map hs
                back $ map->headers m
              assert= (header-get m |content-type) (Some |text/plain)
              assert= (header-get m |x-trace) (Some |abc)
              assert= (&list:count back) 2
              assert=
                header-get (headers->map back) |x-trace
                Some |abc
        'headers-merge $ %{} 'CodeEntry
          :doc "|Merge two header maps case-insensitively with overrides taking precedence."
          :code $ quote $ defn headers-merge (base overrides)
            fn-type $ Fn (Map String String) (Map String String)
              -> $ Map String String
            &map:fold-kv overrides base $ fn (acc k v)
              fn-type $ Fn (Map String String) String String $ -> (Map String String)
              header-set acc k v
          :schema $ quote $ Fn (Map String String) (Map String String)
            -> $ Map String String
        'internal-error $ %{} 'CodeEntry
          :doc "|Build a 500 Internal Server Error plain-text HttpResponse."
          :code $ quote $ defn internal-error (message)
            fn-type $ Fn String $ -> HttpResponse
            error-response 500 message
          :schema $ quote $ Fn String (-> HttpResponse)
        'map->headers $ %{} 'CodeEntry
          :doc "|Convert Map<String, String> into List<HttpHeader> with lowercase header names."
          :code $ quote $ defn map->headers (headers)
            fn-type $ Fn (Map String String)
              -> $ List HttpHeader
            let
                init $ assert-type ([]) (List HttpHeader)
              &map:fold-kv headers init $ fn (acc k v)
                fn-type $ Fn (List HttpHeader) String String $ -> (List HttpHeader)
                append acc $ HttpHeader :name (ascii-lowercase k) :value v
          :schema $ quote $ Fn (Map String String)
            -> $ List HttpHeader
        'method->string $ %{} 'CodeEntry
          :doc "|Format an HttpMethod into its standard HTTP method token string."
          :code $ quote $ defn method->string (method)
            fn-type $ Fn HttpMethod $ -> String
            match method
              (:get) |GET
              (:head) |HEAD
              (:post) |POST
              (:put) |PUT
              (:delete) |DELETE
              (:connect) |CONNECT
              (:options) |OPTIONS
              (:trace) |TRACE
              (:patch) |PATCH
              (:other s) s
          :schema $ quote $ Fn HttpMethod (-> String)
          :tests $ [] $ %{} 'TestEntry (:name |formats-and-compares-methods)
            :code $ quote $ do
              assert=
                method->string $ HttpMethod :get
                , |GET
              assert=
                method->string $ HttpMethod :post
                , |POST
              assert=
                method->string $ HttpMethod :other |PURGE
                , |PURGE
              assert=
                method=? (HttpMethod :get) (HttpMethod :get)
                , true
              assert=
                method=? (HttpMethod :get) (HttpMethod :post)
                , false
              assert=
                method=? (HttpMethod :other |PURGE) (HttpMethod :other |purge)
                , true
              assert=
                method=? (HttpMethod :get) (HttpMethod :other |GET)
                , true
        'method-not-allowed $ %{} 'CodeEntry
          :doc "|Build a 405 Method Not Allowed HttpResponse with an Allow header."
          :code $ quote $ defn method-not-allowed (allowed-methods)
            fn-type $ Fn (List String) (-> HttpResponse)
            let
                allow-value $ join-string allowed-methods "|, "
              with-headers (error-response 405 "|Method Not Allowed")
                [] $ HttpHeader :name |allow :value allow-value
          :schema $ quote $ Fn (List String) (-> HttpResponse)
        'method=? $ %{} 'CodeEntry
          :doc "|Compare two HttpMethod values case-insensitively."
          :code $ quote $ defn method=? (a b)
            fn-type $ Fn HttpMethod HttpMethod $ -> Bool
            =
              ascii-lowercase $ method->string a
              ascii-lowercase $ method->string b
          :schema $ quote $ Fn HttpMethod HttpMethod (-> Bool)
        'no-content $ %{} 'CodeEntry
          :doc "|Build a 204 No Content HttpResponse with an empty body."
          :code $ quote $ defn no-content ()
            fn-type $ Fn $ -> HttpResponse
            let
                empty-headers $ assert-type ([]) (List HttpHeader)
              HttpResponse :status 204 :headers empty-headers :body $ HttpBody :empty
          :schema $ quote $ Fn (-> HttpResponse)
        'not-found $ %{} 'CodeEntry (:doc "|Build a 404 Not Found plain-text HttpResponse.")
          :code $ quote $ defn not-found (message)
            fn-type $ Fn String $ -> HttpResponse
            error-response 404 message
          :schema $ quote $ Fn String (-> HttpResponse)
        'ok-edn $ %{} 'CodeEntry
          :doc "|Build a 200 OK EDN HttpResponse from an EdnValue."
          :code $ quote $ defn ok-edn (value)
            fn-type $ Fn EdnValue $ -> HttpResponse
            edn-response 200 $ edn:format value
          :schema $ quote $ Fn EdnValue (-> HttpResponse)
        'ok-json $ %{} 'CodeEntry
          :doc "|Build a 200 OK JSON HttpResponse from a JsonValue."
          :code $ quote $ defn ok-json (value)
            fn-type $ Fn JsonValue $ -> HttpResponse
            json-response 200 $ json:stringify value
          :schema $ quote $ Fn JsonValue (-> HttpResponse)
          :tests $ [] $ %{} 'TestEntry (:name |builds-ergonomic-http-responses)
            :code $ quote $ let
                txt $ ok-text |hello
                jsn $ ok-json $ JsonValue :object
                  {} $ |ok $ JsonValue :bool true
                created $ created-json $ JsonValue :array
                  [] $ JsonValue :number 1
                edn $ ok-edn $ EdnValue :tag |ok
                nc $ no-content
                br $ bad-request "|invalid input"
                nf $ not-found |missing
                mna $ method-not-allowed $ [] |GET |HEAD
                ie $ internal-error |boom
              assert= (:status txt) 200
              assert= (:body txt) (HttpBody :text |hello)
              assert= (:status jsn) 200
              assert= (:body jsn) (HttpBody :text "|{\"ok\":true}")
              assert=
                header-get
                  headers->map $ :headers jsn
                  , |content-type
                Some "|application/json; charset=utf-8"
              assert= (:status created) 201
              assert= (:body created) (HttpBody :text |[1])
              assert= (:status edn) 200
              assert=
                header-get
                  headers->map $ :headers edn
                  , |content-type
                Some "|application/edn; charset=utf-8"
              assert=
                body->edn $ :body edn
                Result :ok $ EdnValue :tag |ok
              assert= (:status nc) 204
              assert= (:body nc) (HttpBody :empty)
              assert= (:status br) 400
              assert= (:body br) (HttpBody :text "|invalid input")
              assert= (:status nf) 404
              assert= (:body nf) (HttpBody :text |missing)
              assert= (:status mna) 405
              assert=
                header-get
                  headers->map $ :headers mna
                  , |allow
                Some "|GET, HEAD"
              assert= (:status ie) 500
              assert= (:body ie) (HttpBody :text |boom)
        'ok-text $ %{} 'CodeEntry (:doc "|Build a 200 OK plain-text HttpResponse.")
          :code $ quote $ defn ok-text (body)
            fn-type $ Fn String $ -> HttpResponse
            text-response 200 body
          :schema $ quote $ Fn String (-> HttpResponse)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns http.message $ :require
          http.router :refer $ RouteMatch ascii-lowercase match-route text-response json-response error-response with-headers
          http.url :refer $ split-path-query parse-query
    'http.router $ %{} 'FileEntry
      :defs $ {}
        'RouteMatch $ %{} 'CodeEntry
          :code $ quote $ defstruct RouteMatch (:pattern String)
            :params $ Map String String
            :wildcard $ Option String
          :schema $ quote StructDef
        'ascii-lowercase $ %{} 'CodeEntry $ :code
          quote $ defn ascii-lowercase (s)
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
        'cors-headers $ %{} 'CodeEntry $ :code
          quote $ defn cors-headers (allow-origin allow-methods allow-headers)
            fn-type $ Fn String String String $ -> (List HttpHeader)
            [] (HttpHeader :name |access-control-allow-origin :value allow-origin) (HttpHeader :name |access-control-allow-methods :value allow-methods) (HttpHeader :name |access-control-allow-headers :value allow-headers)
        'error-response $ %{} 'CodeEntry $ :code
          quote $ defn error-response (status message)
            fn-type $ Fn Number String $ -> HttpResponse
            text-response status message
        'get-header $ %{} 'CodeEntry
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
        'json-response $ %{} 'CodeEntry
          :code $ quote $ defn json-response (status body)
            fn-type $ Fn Number String $ -> HttpResponse
            let
                headers $ [] $ HttpHeader :name |content-type :value "|application/json; charset=utf-8"
              HttpResponse :status status :headers headers :body $ HttpBody :text body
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
        'match-route $ %{} 'CodeEntry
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
        'set-header $ %{} 'CodeEntry $ :code
          quote $ defn set-header (headers name value)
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
        'split-path-segments $ %{} 'CodeEntry $ :code
          quote $ defn split-path-segments (raw-path)
            fn-type $ Fn String $ -> (List String)
            let
                pq $ split-path-query raw-path
                parts $ split (:path pq) |/
                init-acc $ assert-type ([]) (List String)
              foldl parts init-acc $ fn (acc seg)
                if (&str:empty? seg) acc $ append acc seg
        'text-response $ %{} 'CodeEntry $ :code
          quote $ defn text-response (status body)
            fn-type $ Fn Number String $ -> HttpResponse
            let
                headers $ [] $ HttpHeader :name |content-type :value "|text/plain; charset=utf-8"
              HttpResponse :status status :headers headers :body $ HttpBody :text body
        'with-headers $ %{} 'CodeEntry $ :code
          quote $ defn with-headers (resp extra-headers)
            fn-type $ Fn HttpResponse (List HttpHeader) (-> HttpResponse)
            let
                merged $ foldl extra-headers (:headers resp)
                  fn (acc h)
                    set-header acc (:name h) (:value h)
              HttpResponse :status (:status resp) :headers merged :body $ :body resp
      :ns $ %{} 'NsEntry $ :code
        quote $ ns http.router $ :require
          http.url :refer $ split-path-query percent-decode
    'http.test $ %{} 'FileEntry
      :defs $ {}
        'EchoResponseValue $ %{} 'CodeEntry
          :code $ quote $ defunion EchoResponseValue Tag Number String (Map Tag String)
          :schema $ quote UnionDef
        'demo-server! $ %{} 'CodeEntry
          :code $ quote $ defn demo-server! ()
            serve-http!
              Some $ decode-map-as
                {} (:port 4000) (:host |0.0.0.0) (:response-timeout-ms 30000)
                Map Tag http.core/ServerOptionValue
              , on-request
          :schema $ quote $ Fn (-> FfiTask)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! () (run-tests)
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'mid-call $ %{} 'CodeEntry
          :code $ quote $ defn mid-call () (println "|Calling internal function") &unit
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'on-request $ %{} 'CodeEntry
          :code $ quote $ defn on-request (req) (; println "|Handling request:" req) (; mid-call)
            assert-type
              {} (:status :ok) (:code 200)
                :headers $ {} $ :content-type |application/json
                :body $ format-cirru-edn req
              Map Tag EchoResponseValue
          :schema $ quote $ Fn (Map Tag V)
            -> $ Map Tag EchoResponseValue
            :generics V
            :features :js-ffi
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () (println |Reload) &unit
          :schema $ quote $ Fn (-> Unit) (:features :io)
        'run-tests $ %{} 'CodeEntry
          :code $ quote $ defn run-tests () (println "|%%%% test for lib") (println calcit-filename calcit-dirname)
            assert |native-smoke-must-match $ = |calcit-http-native-ok $ native-smoke
            println "|No tests..."
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns http.test $ :require
          http.core :refer $ serve-http! native-smoke
          http.$meta :refer $ calcit-dirname calcit-filename
    'http.url $ %{} 'FileEntry
      :defs $ {}
        'PathQuery $ %{} 'CodeEntry
          :code $ quote $ defstruct PathQuery (:path String) (:query String)
          :schema $ quote StructDef
        'encode-byte $ %{} 'CodeEntry $ :code
          quote $ defn encode-byte (b)
            fn-type $ Fn Number $ -> String
            let
                hi $ bit-and (bit-shr b 4) 15
                lo $ bit-and b 15
              &str:concat
                &str:concat |% $ hex-nibble hi
                hex-nibble lo
        'encode-query $ %{} 'CodeEntry $ :code
          quote $ defn encode-query (params)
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
        'hex-digit-value $ %{} 'CodeEntry $ :code
          quote $ defn hex-digit-value (ch)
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
        'hex-nibble $ %{} 'CodeEntry $ :code
          quote $ defn hex-nibble (n)
            fn-type $ Fn Number $ -> String
            let
                digits |0123456789ABCDEF
              &str:slice digits n $ &+ n 1
        'is-unreserved-code? $ %{} 'CodeEntry $ :code
          quote $ defn is-unreserved-code? (code)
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
        'parse-percent-byte $ %{} 'CodeEntry $ :code
          quote $ defn parse-percent-byte (s idx total)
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
        'parse-query $ %{} 'CodeEntry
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
          :tests $ [] $ %{} 'TestEntry (:name |parses-and-encodes-query)
            :code $ quote $ let
                parsed $ parse-query |?q=hello+world&tag=a%2Fb&empty
                encoded $ encode-query $ {} (|name "|Ada Lovelace")
              assert= parsed $ {} (|q "|hello world") (|tag |a/b) (|empty |)
              assert= encoded |name=Ada%20Lovelace
              assert= (parse-query encoded)
                {} $ |name "|Ada Lovelace"
        'percent-decode $ %{} 'CodeEntry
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
          :tests $ [] $ %{} 'TestEntry (:name |decodes-ascii-plus-and-utf8)
            :code $ quote $ do
              assert= (percent-decode |hello+world%21) "|hello world!"
              assert= (percent-decode |a%2Fb%3Dc) |a/b=c
              assert= (percent-decode |%E4%B8%AD%E6%96%87) "|中文"
        'percent-encode $ %{} 'CodeEntry $ :code
          quote $ defn percent-encode (s)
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
        'split-path-query $ %{} 'CodeEntry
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
          :tests $ [] $ %{} 'TestEntry (:name |splits-path-query-and-fragment)
            :code $ quote $ do
              assert= (split-path-query |/users?page=2&sort=asc) (PathQuery :path |/users :query |page=2&sort=asc)
              assert= (split-path-query |/users?q=1#top) (PathQuery :path |/users :query |q=1)
              assert= (split-path-query |/health) (PathQuery :path |/health :query |)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns http.url
    'http.util $ %{} 'FileEntry
      :defs $ {}
        'get-dylib-ext $ %{} 'CodeEntry
          :code $ quote $ defmacro get-dylib-ext ()
            match (&get-os) (:macos |.dylib) (:windows |.dll) (_ |.so)
          :schema $ quote $ Macro
            -> $ Expr String
            :capabilities :platform-read
        'get-dylib-path $ %{} 'CodeEntry
          :code $ quote $ defn get-dylib-path (p)
            str (or-current-path calcit-dirname) p $ get-dylib-ext
          :schema $ quote $ Fn String (-> String)
        'or-current-path $ %{} 'CodeEntry
          :code $ quote $ defn or-current-path (p)
            if (blank? p) |. p
          :schema $ quote $ Fn String (-> String)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns http.util $ :require
          http.$meta :refer $ calcit-dirname calcit-filename
