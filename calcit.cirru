
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |app
  :entries $ {}
    :default $ {} (:description "||Browser client bundle") (:init-fn 'app.client/main!) (:mode :js) (:reload-fn 'app.client/reload!) (:target :browser)
      :modules $ [] |recollect/ |respo-ui.calcit/ |ws-edn.calcit/ |cumulo-util.calcit/ |respo-message.calcit/ |cumulo-reel.calcit/ |respo-feather.calcit/ |alerts.calcit/ |respo.calcit/ |js-ffi/
      :type-slots $ {} $ :dispatch-op 'app.schema/Op
    :server $ {} (:description "||Realtime server") (:init-fn 'app.server/main!) (:mode :native) (:reload-fn 'app.server/reload!) (:target :native)
      :modules $ [] |recollect/ |cumulo-util.calcit/ |cumulo-reel.calcit/ |calcit.std/ |calcit-wss/
      :type-slots $ {} $ :dispatch-op 'app.schema/Op
    :wasi-host $ {} (:init-fn 'app.wasi-host/main!) (:mode :native) (:reload-fn 'app.wasi-host/reload!) (:target :native)
      :modules $ [] |calcit-wss/ |calcit.std/
    :wasi-server $ {} (:init-fn 'app.wasi-server/main!) (:mode :native) (:reload-fn 'app.wasi-server/reload!) (:target :wasm)
      :modules $ [] |recollect/ |calcit.std/ |cumulo-reel.calcit/ |calcit-wss/
  :files $ {}
    'app.client $ %{} 'FileEntry
      :defs $ {}
        '*connected? $ %{} 'CodeEntry (:doc "|Whether the active ws-edn generation is open.")
          :code $ quote $ defref *connected? false
          :schema $ quote $ Ref Bool
        '*mounted? $ %{} 'CodeEntry
          :code $ quote $ defref *mounted? false
          :schema $ quote $ Ref Bool
        '*states $ %{} 'CodeEntry
          :code $ quote $ defref *states
            {} $ :states $ {}
              :cursor $ []
          :schema $ quote $ Ref (Map Tag respo.schema/StateValue)
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store (OfflineProjection :initial)
          :schema $ quote $ Ref ClientProjection
        '*sync-revision $ %{} 'CodeEntry
          :code $ quote $ defref *sync-revision 0
          :schema $ quote $ Ref Number
        '*ws-client $ %{} 'CodeEntry
          :doc "|Current nominal ws-edn client retained across browser recovery events."
          :code $ quote $ defref *ws-client None
          :schema $ quote $ Ref (Option ws-edn.client/WsClient)
        'ClientPatchError $ %{} 'CodeEntry
          :code $ quote $ defenum ClientPatchError (:revision-mismatch Number Number) (:invalid-patch recollect.edn-diff/TwigPatchError) (:invalid-projection String)
          :schema $ quote EnumDef
        'ClientProjection $ %{} 'CodeEntry
          :code $ quote $ defunion ClientProjection OfflineProjection ReadyProjection
          :schema $ quote UnionDef
        'ConnectionRecoveryAction $ %{} 'CodeEntry (:doc "|Deterministic browser recovery choice.")
          :code $ quote $ defenum ConnectionRecoveryAction (:none) (:reconnect) (:connect)
          :schema $ quote EnumDef
        'DayjsFactoryHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DayjsFactoryHost
            .extend! $ Fn app.client/DayjsFactoryHost app.client/DayjsPluginHost $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :extend! |extend
          :schema $ quote Trait
        'DayjsPluginHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DayjsPluginHost
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'NavigatorConnectionHost $ %{} 'CodeEntry
          :code $ quote $ deftrait NavigatorConnectionHost (:onLine 'Bool)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'OfflineProjection $ %{} 'CodeEntry
          :code $ quote $ defenum OfflineProjection (:initial) (:offline)
          :schema $ quote EnumDef
        'ParsedUrlHost $ %{} 'CodeEntry
          :code $ quote $ deftrait ParsedUrlHost (:query 'app.client/ParsedUrlQueryHost)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'ParsedUrlQueryHost $ %{} 'CodeEntry
          :code $ quote $ deftrait ParsedUrlQueryHost
            :host $ JsNullish String
            :port $ JsNullish String
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
          :schema $ quote Trait
        'ReadyProjection $ %{} 'CodeEntry
          :code $ quote $ defstruct ReadyProjection
            :store $ Map Tag app.schema/DataValue
          :schema $ quote StructDef
        'ack-sync! $ %{} 'CodeEntry
          :code $ quote $ defn ack-sync! (revision)
            ws-send! $ schema/client-message-to-wire $ schema/ClientMessage :sync/ack revision
          :schema $ quote $ Fn Number (-> Unit) (:features :state)
        'apply-server-patch! $ %{} 'CodeEntry
          :code $ quote $ defn apply-server-patch! (base-revision revision changes)
            match @*store
              (OfflineProjection _) (request-snapshot!)
              (ReadyProjection ready)
                match
                  validate-server-patch (:store ready) @*sync-revision base-revision changes
                  (:ok decoded-store)
                    do
                      reset! *store $ ReadyProjection :store decoded-store
                      reset! *sync-revision revision
                      notify-render!
                      ack-sync! revision
                  (:err error)
                    do
                      match error
                        (:revision-mismatch expected actual)
                          console-warn! $ str |Sync-revision-mismatch-expected= expected |,-actual= actual
                        (:invalid-patch patch-error)
                          console-error! $ str |Failed-to-apply-server-patch:_ $ twig-patch-error-message patch-error
                        (:invalid-projection reason)
                          console-error! $ str "|Invalid patched projection: " reason
                      request-snapshot!
          :schema $ quote $ Fn Number Number (List TwigChange) (-> Unit) (:features :io :state)
        'choose-recovery-action $ %{} 'CodeEntry
          :doc "|Choose whether a visible online page should reconnect or create a client."
          :code $ quote $ defn choose-recovery-action (connected? has-client? visible? online?)
            if (and visible? online?)
              if connected? (ConnectionRecoveryAction :none)
                if has-client? (ConnectionRecoveryAction :reconnect) (ConnectionRecoveryAction :connect)
              ConnectionRecoveryAction :none
          :schema $ quote $ Fn Bool Bool Bool Bool (-> ConnectionRecoveryAction)
          :tests $ [] $ %{} 'TestEntry (:name |selects-deterministic-browser-recovery)
            :code $ quote $ do
              assert= (ConnectionRecoveryAction :none) (choose-recovery-action true true true true)
              assert= (ConnectionRecoveryAction :none) (choose-recovery-action false true false true)
              assert= (ConnectionRecoveryAction :none) (choose-recovery-action false true true false)
              assert= (ConnectionRecoveryAction :reconnect) (choose-recovery-action false true true true)
              assert= (ConnectionRecoveryAction :connect) (choose-recovery-action false false true true)
            :tags $ #{} :client
        'connect! $ %{} 'CodeEntry
          :code $ quote $ defn connect! ()
            let
                loc $ js-ffi.browser/location-snapshot
                parse-url $ js-cast url-parse $ Fn String Bool (-> app.client/ParsedUrlHost) (:features :js-ffi)
                url-obj $ parse-url (:href loc) true
                query $ url-obj :query
                host-value $ query :host
                port-value $ query :port
                host $ .unwrap-or (js-nullish->option host-value) (:hostname loc)
                port $ .unwrap-or (js-nullish->option port-value)
                  str $ :port config/site
                ws-url $ if config/dev? (str |ws:// host |: port) |wss://timegrass.topix.im/ws
              js/console.info |[connection] |opening ws-url
              reset! *store $ OfflineProjection :initial
              notify-render!
              reset! *ws-client $ Some $ ws-connect! ws-url
                {}
                  :on-open $ fn (event) (js/console.info |[connection] |open ws-url) (reset! *connected? true) (request-snapshot!) (send-activity!) (simulate-login!)
                  :on-close $ fn (event) (reset! *connected? false)
                    reset! *store $ OfflineProjection :offline
                    notify-render!
                    js/console.error |[connection] |closed ws-url
                  :on-data on-server-data
                  :heartbeat-timeout-ms 75000
              , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op)
            match op
              (:states ignored-cursor ignored-state) &unit
              _ $ js-ffi.shared/console-info! $ str-spaced |[operation] |sending
                str $ &enum:nth op 0
            match op
              (:states cursor s)
                do
                  reset! *states $ update-states @*states cursor s
                  notify-render!
              (:effect/connect) (connect!)
              _ $ ws-send! $ schema/client-message-to-wire (schema/ClientMessage :dispatch op)
            , &unit
          :schema $ quote $ Fn schema/Op (-> Unit) (:features :io :state)
          :tests $ [] $ %{} 'TestEntry
            :name |state-update-preserves-mixed-cursor-and-returns-unit
            :code $ quote $
              fn ()
                fn-type $ Fn (-> Unit) (:features :io :state) (:open :decode)
                let
                    saved @*states
                    cursor $ [] :panel |task-1 7
                    state $ {} $ :text |Draft
                    base $ assert-type ({}) (Map Tag respo.schema/StateValue)
                    initial $ -> base (assoc :other |unchanged)
                      assoc :states $ {} $ :peer
                        {} $ :data |untouched
                  reset! *states initial
                  let
                      returned $ dispatch! $ schema/Op :states
                        decode-map-as cursor $ List app.schema/StateKey
                        , state
                      updated @*states
                    reset! *states saved
                    assert= &unit returned
                    assert= (Some |unchanged)
                      schema/read-path updated $ [] :other
                    assert= (Some |untouched)
                      schema/read-path updated $ [] :states :peer :data
                    assert= (Some state)
                      schema/read-path updated $ [] :states :panel |task-1 7 :data
                , &unit
            :tags $ #{} :client :js
        'dispatch-render-operation! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch-render-operation! (raw)
            if (enum? raw)
              match (schema/decode-operation raw)
                (:ok operation) (dispatch! operation)
                (:err error)
                  match error $
                    :invalid message
                    raise message
              raise "|Expected application operation enum"
            , &unit
          :schema $ quote $ Fn Input (-> Unit) (:generics Input) (:features :io :js-ffi :state) (:open :decode)
          :tests $ []
            %{} 'TestEntry (:expect-trap "|Expected application operation enum")
              :name |rejects-invalid-render-operation-without-state-change
              :code $ quote $ do (dispatch-render-operation! |invalid) &unit
              :tags $ #{} :client :js
            %{} 'TestEntry
              :name |checked-render-operation-preserves-mixed-cursor-and-returns-unit
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state) (:open :decode)
                  let
                      saved @*states
                      cursor $ [] :panel |task-1 7
                      state $ {} $ :text |Draft
                      base $ assert-type ({}) (Map Tag respo.schema/StateValue)
                      initial $ -> base (assoc :other |unchanged)
                        assoc :states $ {} $ :peer
                          {} $ :data |untouched
                    reset! *states initial
                    let
                        returned $ dispatch-render-operation! $ schema/Op :states
                          decode-map-as cursor $ List app.schema/StateKey
                          , state
                        updated @*states
                      reset! *states saved
                      assert= &unit returned
                      assert= (Some |unchanged)
                        schema/read-path updated $ [] :other
                      assert= (Some |untouched)
                        schema/read-path updated $ [] :states :peer :data
                      assert= (Some state)
                        schema/read-path updated $ [] :states :panel |task-1 7 :data
                  , &unit
              :tags $ #{} :client :js
            %{} 'TestEntry (:name |accepts-framework-list-cursor-dispatch)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state) (:open :decode)
                  let
                      saved @*states
                      cursor $ [] :panel |task-1 7
                      state $ {} $ :text |Draft
                      base $ assert-type ({}) (Map Tag respo.schema/StateValue)
                      initial $ -> base (assoc :other |unchanged)
                        assoc :states $ {} $ :peer
                          {} $ :data |untouched
                    reset! *states initial
                    let
                        returned $ dispatch-render-operation! $ schema/RawEnvelope :states cursor state
                        updated @*states
                      reset! *states saved
                      assert= &unit returned
                      assert= (Some |unchanged)
                        schema/read-path updated $ [] :other
                      assert= (Some |untouched)
                        schema/read-path updated $ [] :states :peer :data
                      assert= (Some state)
                        schema/read-path updated $ [] :states :panel |task-1 7 :data
                  , &unit
              :tags $ #{} :client :js
            %{} 'TestEntry (:expect-trap "|Invalid states cursor:") (:name |rejects-invalid-render-operation-cursor)
              :code $ quote $ let
                  bad-cursor $ ->
                    assert-type ([]) (List schema/DataValue)
                    append :panel
                    append true
                dispatch-render-operation! $ schema/RawEnvelope :states bad-cursor $ {} (:text |Invalid)
                , &unit
              :tags $ #{} :client :js
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            let
                dayjs-host $ js-cast dayjs 'DayjsFactoryHost
                plugin $ js-cast week-of-year 'DayjsPluginHost
              dayjs-host .extend! plugin
            println "|Running mode:" $ if config/dev? |dev |release
            if config/dev? $ calcit.js/load-console-formatter!
            reset! *mounted? true
            render-app!
            connect!
            on-page-touch $ fn ()
              match @*store
                (OfflineProjection offline)
                  when
                    = offline $ OfflineProjection :offline
                    recover-connection!
                (ReadyProjection _) &unit
              , &unit
            js/window.addEventListener |visibilitychange $ fn (event)
              when @*connected? $ send-activity!
              , &unit
            visibility-heartbeat
              fn ()
                when @*connected? $ ws-send! $ schema/client-message-to-wire (schema/ClientMessage :sync/heartbeat @*sync-revision)
                , &unit
              , 3000
            println "|App started!"
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'mount-target $ %{} 'CodeEntry
          :code $ quote $ def mount-target
            (query-selector |.app) .unwrap
          :schema $ quote respo.dom/DomElement
        'notify-render! $ %{} 'CodeEntry
          :code $ quote $ defn notify-render! ()
            when @*mounted? $ render-app!
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'on-server-data $ %{} 'CodeEntry
          :code $ quote $ defn on-server-data (data)
            match (schema/decode-server-message-edn data)
              (:ok message)
                match message
                  (:snapshot revision store)
                    do
                      reset! *store $ ReadyProjection :store store
                      reset! *sync-revision revision
                      notify-render!
                      ack-sync! revision
                  (:patch base-revision revision changes) (apply-server-patch! base-revision revision changes)
                  (:effect/pong) &unit
              (:err error)
                js-ffi.shared/console-error! $ str-spaced "|Invalid server message:" error
          :schema $ quote $ Fn EdnValue (-> Unit) (:features :io :js-ffi :state)
        'recover-connection! $ %{} 'CodeEntry
          :doc "|Apply the typed browser recovery policy to the retained ws-edn client."
          :code $ quote $ defn recover-connection! ()
            let
                navigator-node $ js-cast js/navigator 'app.client/NavigatorConnectionHost
                visible? $ match (js-ffi.browser/visibility-state)
                  (:visible) true
                  _ false
                online? $ .-onLine navigator-node
                client-option @*ws-client
                has-client? $ match client-option
                  (:some client) true
                  (:none) false
                action $ choose-recovery-action @*connected? has-client? visible? online?
              match action
                (:none) &unit
                (:connect) (connect!)
                (:reconnect)
                  match client-option
                    (:some client)
                      do (assert-traits client WsClientOps) (client .reconnect)
                    (:none) &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            let
                show-hud! $ js-cast hud! $ Fn String (JsNullish String) (-> Unit) (:features :js-ffi)
              if
                .some? $ js-nullish->option client-errors
                show-hud! |error $ str client-errors
                do (show-hud! |inactive |) (clear-cache!) (render-app!) (ws-set-on-data! on-server-data) (println "|Code updated.")
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :doc "|Render the selected root-state value directly at the component boundary. A missing state still reaches the existing nil/offline behavior; do not eagerly unwrap or decode before comp-container chooses its branch."
          :code $ quote $ defn render-app! ()
            render! mount-target
              match @*store
                (OfflineProjection offline)
                  match offline
                    (:initial) (app.comp.container/comp-offline :initial)
                    (:offline) (app.comp.container/comp-offline :offline)
                (ReadyProjection ready)
                  match (get @*states :states)
                    (:some value)
                      comp-container value $ :store ready
                    (:none)
                      comp-container None $ :store ready
              fn (op)
                fn-type $ Fn schema/Op (-> Unit) (:features :io :state)
                dispatch! op
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'request-snapshot! $ %{} 'CodeEntry
          :code $ quote $ defn request-snapshot! ()
            ws-send! $ schema/client-message-to-wire $ schema/ClientMessage :sync/resume @*sync-revision
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'send-activity! $ %{} 'CodeEntry
          :code $ quote $ defn send-activity! ()
            if (activity/page-visible?)
              ws-send! $ schema/client-message-to-wire $ schema/ClientMessage :sync/active @*sync-revision
              ws-send! $ schema/client-message-to-wire $ schema/ClientMessage :sync/idle @*sync-revision
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'simulate-login! $ %{} 'CodeEntry
          :code $ quote $ defn simulate-login! ()
            match
              storage-get $ :storage-key config/site
              (:some raw)
                do (println "|Found storage.")
                  match (edn:parse raw)
                    (:ok edn)
                      match edn
                        (:list items)
                          if
                            &= 2 $ &list:count items
                            match (&list:nth items 0)
                              (:string username)
                                match (&list:nth items 1)
                                  (:string password)
                                    dispatch! $ schema/Op :user/log-in $ [] username password
                                  _ $ println "|Invalid saved login credentials"
                              _ $ println "|Invalid saved login credentials"
                            println "|Invalid saved login credentials"
                        _ $ println "|Invalid saved login credentials"
                    (:err reason) (raise reason)
              (:none) (println "|Found no storage.")
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
          :tests $ [] $ %{} 'TestEntry (:name |returns-unit-with-isolated-storage)
            :code $ quote $ assert= &unit (simulate-login!)
            :tags $ #{} :auto-login-contract :js
        'validate-server-patch $ %{} 'CodeEntry
          :doc "|Apply one validated patch batch only when its base revision matches the local state."
          :code $ quote $ defn validate-server-patch (store local-revision base-revision changes)
            if (= base-revision local-revision)
              match (schema/store->twig-val store)
                (:ok base-twig)
                  match (try-patch-twig-val base-twig changes)
                    (:ok next-twig)
                      match (schema/twig-val->tag-map next-twig)
                        (:ok decoded-store) (Result :ok decoded-store)
                        (:err reason)
                          Result :err $ ClientPatchError :invalid-projection reason
                    (:err error)
                      Result :err $ ClientPatchError :invalid-patch error
                (:err reason)
                  Result :err $ ClientPatchError :invalid-projection reason
              Result :err $ ClientPatchError :revision-mismatch base-revision local-revision
          :schema $ quote $ Fn (Map Tag schema/DataValue) Number Number (List TwigChange)
            -> $ Result (Map Tag schema/DataValue) ClientPatchError
          :tests $ []
            %{} 'TestEntry (:name |accepts-valid-revisioned-patch)
              :code $ quote $ let
                  store $ {} $ :value 1
                  changes $ [] $ TwigChange :assoc (TwigKey :tag |value) (TwigVal :number 2)
                assert=
                  Result :ok $ {} $ :value 2
                  validate-server-patch store 7 7 changes
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-patched-projection)
              :code $ quote $ let
                  store $ {} $ :value 1
                  changes $ [] $ TwigChange :replace (TwigVal :number 42)
                match (validate-server-patch store 7 7 changes)
                  (:err error)
                    match error
                      (:invalid-projection _) &unit
                      _ $ raise |Expected-invalid-projection
                  (:ok _) (raise |Expected-invalid-projection)
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-revision-mismatch)
              :code $ quote $ let
                  store $ {} $ :value 1
                  changes $ [] $ TwigChange :assoc (TwigKey :tag |value) (TwigVal :number 2)
                assert=
                  Result :err $ ClientPatchError :revision-mismatch 8 7
                  validate-server-patch store 7 8 changes
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-patch-atomically)
              :code $ quote $ let
                  store $ {} $ :stable 1
                  changes $ []
                    TwigChange :assoc (TwigKey :tag |temporary) (TwigVal :number 2)
                    TwigChange :update (TwigKey :tag |missing)
                      TwigChange :replace $ TwigVal :number 3
                  expected $ Result :err $ ClientPatchError :invalid-patch
                    TwigPatchError :missing-key $ TwigKey :tag |missing
                assert= expected $ validate-server-patch store 9 9 changes
                assert=
                  {} $ :stable 1
                  , store
              :tags $ #{} :client
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.client $ :require
          respo.core :refer $ render! clear-cache! realize-ssr!
          respo.cursor :refer $ update-states
          app.comp.container :refer $ comp-container
          app.schema :as schema
          app.config :as config
          ws-edn.client :refer $ ws-connect! ws-send! ws-set-on-data! WsClientOps
          cumulo-util.core :refer $ on-page-touch visibility-heartbeat
          |url-parse :default url-parse
          |bottom-tip :default hud!
          |dayjs :default dayjs
          cumulo-util.activity :as activity
          js-ffi.shared :refer $ console-warn! console-error!
          respo.ffi.browser :refer $ query-selector
          js-ffi.browser :refer $ storage-get
          |./calcit.build-errors.mjs :default client-errors
          |dayjs/plugin/weekOfYear.js :default week-of-year
          recollect.edn-diff :refer $ TwigChange TwigKey TwigVal TwigPatchError try-patch-twig-val twig-patch-error-message
    'app.comp.container $ %{} 'FileEntry
      :defs $ {}
        'OfflineStatus $ %{} 'CodeEntry
          :code $ quote $ defenum OfflineStatus (:initial) (:offline)
          :schema $ quote EnumDef
        'comp-container $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-container (states store)
            let
                render-loaded $ fn ()
                  fn-type $ Fn $ -> respo.schema/Element
                  let
                      states $ decode-map-as states 'Map
                      store $ decode-map-as store 'Map
                      session $ match (calcit.core/get store :session)
                        (:some value) (decode-map-as value 'Map)
                        (:none)
                          raise "|decode-map-as failed at $.session: missing required Map"
                      router $ let
                          read-session-router $ fn ()
                            fn-type $ Fn $ -> Map
                            match (calcit.core/get session :router)
                              (:some value) (decode-map-as value 'Map)
                              (:none)
                                raise "|decode-map-as failed at $.session.router: missing required Map"
                        match (calcit.core/get store :router)
                          (:some value)
                            match (try-decode-map-as value 'Map)
                              (:ok m) m
                              (:err _) (read-session-router)
                          (:none) (read-session-router)
                      logged-in? $ match (calcit.core/get store :logged-in?)
                        (:some value) (decode-map-as value 'Bool)
                        (:none) (decode-map-as None 'Bool)
                      count-members $ decode-map-as (get store :count) (Option Number)
                      route-name $ match (calcit.core/get router :name)
                        (:some value) (decode-map-as value 'Tag)
                        (:none) (decode-map-as None 'Tag)
                    div
                      {} $ :class-name css-container
                      comp-navigation logged-in? count-members route-name
                      if logged-in?
                        match route-name
                          :home $ assert-type
                            comp-overview (>> states :overview)
                              match (calcit.core/get store :today)
                                (:some value) (decode-map-as value 'String)
                                (:none) (decode-map-as None 'String)
                              match (calcit.core/get router :data)
                                (:some data)
                                  match (try-decode-map-as data 'Map)
                                    (:ok data-map)
                                      match (calcit.core/get data-map :tasks)
                                        (:some v)
                                          decode-map-as v $ Map String $ Map Tag Dynamic
                                        (:none)
                                          assert-type ({})
                                            Map String $ Map Tag schema/DataValue
                                    (:err _)
                                      assert-type ({})
                                        Map String $ Map Tag schema/DataValue
                                (:none)
                                  assert-type ({})
                                    Map String $ Map Tag schema/DataValue
                            , respo.schema/ChildNode
                          :history $ assert-type
                            comp-history (>> states :history)
                              match (calcit.core/get router :data)
                                (:some data)
                                  match (try-decode-map-as data 'Map)
                                    (:ok data-map)
                                      match (calcit.core/get data-map :week)
                                        (:some v)
                                          decode-map-as v $ Map Tag Dynamic
                                        (:none)
                                          assert-type ({}) (Map Tag schema/DataValue)
                                    (:err _)
                                      assert-type ({}) (Map Tag schema/DataValue)
                                (:none)
                                  assert-type ({}) (Map Tag schema/DataValue)
                              match (calcit.core/get router :data)
                                (:some data)
                                  match (try-decode-map-as data 'Map)
                                    (:ok data-map)
                                      match (calcit.core/get data-map :tasks)
                                        (:some v)
                                          decode-map-as v $ Map String $ Map Tag Dynamic
                                        (:none)
                                          assert-type ({})
                                            Map String $ Map Tag schema/DataValue
                                    (:err _)
                                      assert-type ({})
                                        Map String $ Map Tag schema/DataValue
                                (:none)
                                  assert-type ({})
                                    Map String $ Map Tag schema/DataValue
                            , respo.schema/ChildNode
                          :notes $ assert-type
                            comp-notes-page (>> states :notes)
                              match (calcit.core/get router :data)
                                (:some value)
                                  decode-map-as value $ Map String $ Map Tag Dynamic
                                (:none)
                                  decode-map-as None $ Map String $ Map Tag Dynamic
                              match (calcit.core/get session :router)
                                (:some session-router)
                                  match (try-decode-map-as session-router 'Map)
                                    (:ok router-map)
                                      match (calcit.core/get router-map :data)
                                        (:some v)
                                          decode-map-as v $ Map Tag Number
                                        (:none)
                                          assert-type ({}) (Map Tag Number)
                                    (:err _)
                                      assert-type ({}) (Map Tag Number)
                                (:none)
                                  assert-type ({}) (Map Tag Number)
                            , respo.schema/ChildNode
                          :profile $ assert-type
                            comp-profile
                              match (calcit.core/get store :user)
                                (:some value)
                                  decode-map-as value $ Map Tag Dynamic
                                (:none)
                                  decode-map-as None $ Map Tag Dynamic
                              match (calcit.core/get router :data)
                                (:some value)
                                  decode-map-as value $ Map Number String
                                (:none)
                                  decode-map-as None $ Map Number String
                            , respo.schema/ChildNode
                          _ $ assert-type
                            <> $ str "|404 page:" router
                            , respo.schema/ChildNode
                        assert-type
                          comp-login $ >> states :login
                          , respo.schema/ChildNode
                      comp-status-color $ decode-map-as (get store :color) (Option String)
                      if dev?
                        Some $ comp-inspect |Store store $ {} (:bottom 0) (:left 0) (:z-index 9999)
                        , None
                      comp-messages
                        match (calcit.core/get session :messages)
                          (:some value)
                            decode-map-as value $ Map String Dynamic
                          (:none)
                            decode-map-as None $ Map String Dynamic
                        {}
                        fn (info d!)
                          fn-type $ Fn (Map Tag respo-message.schema/MessageField)
                            Fn schema/Op $ -> Unit
                            -> Unit
                          match (get info :id)
                            (:some id-val)
                              match (try-decode-map-as id-val 'String)
                                (:ok id)
                                  d! $ schema/Op :session/remove-message id
                                (:err _) &unit
                            (:none) &unit
                      if dev?
                        Some $ comp-reel
                          match (calcit.core/get store :reel-length)
                            (:some value) (decode-map-as value 'Number)
                            (:none) (decode-map-as None 'Number)
                          {}
                        , None
              if (enum? store)
                match store
                  (:initial)
                    assert-type (comp-offline :initial) respo.schema/ChildNode
                  (:offline)
                    assert-type (comp-offline :offline) respo.schema/ChildNode
                  _ $ assert-type (render-loaded) respo.schema/ChildNode
                assert-type (render-loaded) respo.schema/ChildNode
          :schema $ quote $ Fn Dynamic Dynamic (-> respo.schema/Component) (:features :io :state) (:open :decode)
          :tests $ []
            %{} 'TestEntry (:name |offline-skips-store-boundary)
              :code $ quote $ let
                  check-offline $ fn (states status expected)
                    fn-type $ Fn T OfflineStatus String (-> Unit) (:generics T) (:features :io :state) (:open :decode)
                    let
                        child $ match
                          .unwrap $ :tree $ comp-container states status
                          (:component value) value
                          (:element _) (raise |Expected-offline-component)
                        root $ match
                          .unwrap $ :tree child
                          (:element value) value
                          (:component _) (raise |Expected-offline-element)
                        link $ match
                          .unwrap $ :node $ .unwrap
                            nth (:children root) 2
                          (:element value) value
                          (:component _) (raise |Expected-reconnect-element)
                        label $ match
                          .unwrap $ :node $ .unwrap
                            nth (:children link) 0
                          (:element value) value
                          (:component _) (raise |Expected-offline-label)
                      assert= :comp-offline $ :name child
                      assert=
                        [] $ [] :inner-text expected
                        :attrs label
                    , &unit
                check-offline None (OfflineStatus :initial) |Loading...
                check-offline 7 (OfflineStatus :offline) "|Socket broken! Click to retry."
              :tags $ #{} :container-contract :js
            %{} 'TestEntry (:name |preserves-unknown-route-and-extra-fields)
              :code $ quote $ let
                  empty-dv $ assert-type ({}) (Map schema/DataValue schema/DataValue)
                  empty-tag-dv $ assert-type ({}) (Map Tag schema/DataValue)
                  route $ -> empty-dv (assoc :name :unknown) (assoc :data 7) (assoc |extra |preserved)
                  store $ -> empty-tag-dv (assoc :logged-in? true) (assoc :count 1) (assoc :router route)
                    assoc :session $ -> empty-tag-dv (assoc :messages empty-dv)
                      assoc :router $ -> empty-tag-dv (assoc :name :ignored) (assoc :data empty-dv)
                  states $ -> empty-dv
                    assoc :cursor $ []
                    assoc |extra |preserved
                  component $ comp-container states store
                  root $ match
                    .unwrap $ :tree component
                    (:element value) value
                    (:component _) (raise |Expected-container-element)
                  content $ match
                    .unwrap $ :node $ .unwrap
                      nth (:children root) 1
                    (:element value) value
                    (:component _) (raise |Expected-fallback-element)
                assert=
                  <> $ str "|404 page:" route
                  , content
                assert= (Some |preserved) (get states |extra)
                assert= (Some 7) (get route :data)
              :tags $ #{} :container-contract :js
            %{} 'TestEntry (:name |preserves-session-router-fallback)
              :code $ quote $ let
                  route $ {} (:name :unknown-session)
                    :data $ []
                  store $ {} (:logged-in? true) (:count 1) (:router :not-a-map)
                    :session $ {}
                      :messages $ {}
                      :router route
                  component $ comp-container
                    {} $ :cursor $ []
                    , store
                  root $ match
                    .unwrap $ :tree component
                    (:element value) value
                    (:component _) (raise |Expected-container-element)
                  content $ match
                    .unwrap $ :node $ .unwrap
                      nth (:children root) 1
                    (:element value) value
                    (:component _) (raise |Expected-fallback-element)
                assert=
                  <> $ str "|404 page:" route
                  , content
              :tags $ #{} :container-contract :js
            %{} 'TestEntry (:name |rejects-non-map-loaded-boundaries)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state) (:open :decode)
                  let
                      store $ {} (:logged-in? true) (:count 1)
                        :router $ {} (:name :unknown)
                          :data $ {}
                        :session $ {} $ :messages ({})
                    assert= true $ match
                      try-js $ do
                        comp-container ({}) 7
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do (comp-container 7 store) false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        comp-container ({}) (assoc store :session 7)
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                  , &unit
              :tags $ #{} :container-contract :js
            %{} 'TestEntry
              :name |router-fallback-is-lazy-and-handles-absent-nil-false
              :code $ quote $ let
                  empty-dv $ assert-type ({}) (Map schema/DataValue schema/DataValue)
                  empty-tag-dv $ assert-type ({}) (Map Tag schema/DataValue)
                  route $ -> empty-tag-dv (assoc :name :fallback-route) (assoc :data 7)
                  base $ -> empty-tag-dv (assoc :logged-in? true) (assoc :count 1)
                    assoc :session $ -> empty-tag-dv (assoc :messages empty-dv) (assoc :router route)
                  check-route $ fn (store expected-route)
                    fn-type $ Fn (Map Tag schema/DataValue) (Map Tag schema/DataValue) (-> Unit) (:features :io :state) (:open :decode)
                    let
                        root $ match
                          .unwrap $ :tree $ comp-container
                            {} $ :cursor $ []
                            , store
                          (:element value) value
                          (:component _) (raise |Expected-container-element)
                        content $ match
                          .unwrap $ :node $ .unwrap
                            nth (:children root) 1
                          (:element value) value
                          (:component _) (raise |Expected-fallback-element)
                      assert=
                        <> $ str "|404 page:" expected-route
                        , content
                    , &unit
                check-route base route
                check-route (assoc base :router None) route
                check-route (assoc base :router false) route
                check-route
                  assoc (assoc base :router route) :session $ -> empty-tag-dv (assoc :router 7) (assoc :messages empty-dv)
                  , route
              :tags $ #{} :container-contract :js
            %{} 'TestEntry
              :name |missing-required-session-and-router-have-field-paths
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state) (:open :decode)
                  let
                      states $ {} $ :cursor ([])
                    assert= true $ match
                      try-js $ do
                        comp-container states $ {}
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message)
                        = "|decode-map-as failed at $.session: missing required Map" message
                    assert= true $ match
                      try-js $ do
                        comp-container states $ {} (:logged-in? true) (:count 1)
                          :session $ {} $ :messages ({})
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message)
                        = "|decode-map-as failed at $.session.router: missing required Map" message
                  , &unit
              :tags $ #{} :container-contract :js
            %{} 'TestEntry (:name |preserves-logged-out-false-and-optional-count)
              :code $ quote $ let
                  empty-dv $ assert-type ({}) (Map schema/DataValue schema/DataValue)
                  empty-tag-dv $ assert-type ({}) (Map Tag schema/DataValue)
                  states $ {} $ :cursor ([] :container |panel 7)
                  store $ -> empty-tag-dv (assoc :logged-in? false)
                    assoc :router $ -> empty-tag-dv $ assoc :name :unknown
                    assoc :session $ -> empty-tag-dv $ assoc :messages empty-dv
                  check-login $ fn (candidate)
                    fn-type $ Fn (Map Tag schema/DataValue) (-> Unit) (:features :io :state) (:open :decode)
                    let
                        root $ match
                          .unwrap $ :tree $ comp-container states candidate
                          (:element value) value
                          (:component _) (raise |Expected-container-element)
                        content $ match
                          .unwrap $ :node $ .unwrap
                            nth (:children root) 1
                          (:component value) value
                          (:element _) (raise |Expected-login-component)
                      assert= :comp-login $ :name content
                    , &unit
                check-login store
                check-login $ assoc store :count 0
                assert= (Some false) (get store :logged-in?)
                assert= None $ get store :count
              :tags $ #{} :container-contract :js
            %{} 'TestEntry (:name |preserves-navigation-scalar-validation-order)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state) (:open :decode)
                  let
                      empty-dv $ assert-type ({}) (Map schema/DataValue schema/DataValue)
                      empty-tag-dv $ assert-type ({}) (Map Tag schema/DataValue)
                      states $ {} $ :cursor ([])
                      store $ -> empty-tag-dv (assoc :logged-in? 7) (assoc :count |bad-count)
                        assoc :router $ -> empty-tag-dv $ assoc :name 7
                        assoc :session $ -> empty-tag-dv $ assoc :messages empty-dv
                      logged-in-error $ match
                        try-js $ decode-map-as 7 'Bool
                        (:ok __try_ok) __try_ok
                        (:err message) message
                      count-error $ match
                        try-js $ decode-map-as (Some |bad-count) (Option Number)
                        (:ok __try_ok) __try_ok
                        (:err message) message
                      name-error $ match
                        try-js $ decode-map-as 7 'Tag
                        (:ok __try_ok) __try_ok
                        (:err message) message
                    assert= logged-in-error $ match
                      try-js $ comp-container states store
                      (:ok __try_ok) __try_ok
                      (:err message) message
                    assert= count-error $ match
                      try-js $ comp-container states $ assoc store :logged-in? false
                      (:ok __try_ok) __try_ok
                      (:err message) message
                    assert= name-error $ match
                      try-js $ comp-container states $ dissoc (assoc store :logged-in? false) :count
                      (:ok __try_ok) __try_ok
                      (:err message) message
                  , &unit
              :tags $ #{} :container-contract :js
        'comp-offline $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-offline (state)
            div
              {} $ :class-name css-offline
              div $ {} $ :style
                {} $ :height 0
              div $ {} $ :style
                {}
                  :background-image $ str "|url(" (:icon config/site) "|)"
                  :width 128
                  :height 128
                  :background-size :contain
              span
                {}
                  :style $ {} $ :cursor :pointer
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/Op :effect/connect
                <>
                  if (= :initial state) |Loading... "|Socket broken! Click to retry."
                  {} (:font-family ui/font-fancy) (:font-weight 100) (:font-size 24)
          :schema $ quote $ Fn Tag (-> respo.schema/Component)
        'comp-status-color $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-status-color (color)
            div $ {} (:class-name css-status-color)
              :style $ match color
                (:some value)
                  {} $ :background-color value
                (:none) ({})
          :schema $ quote $ Fn (Option String) (-> respo.schema/Component)
        'css-container $ %{} 'CodeEntry
          :code $ quote $ defstyle css-container
            {} $ |$0 $ merge ui/global ui/fullscreen ui/column
          :schema $ quote String
        'css-offline $ %{} 'CodeEntry
          :code $ quote $ defstyle css-offline
            {} $ |$0 offline-style
          :schema $ quote String
        'css-status-color $ %{} 'CodeEntry
          :code $ quote $ defstyle css-status-color
            {}
              |$0 $ {} (:width 16) (:height 16) (:position :absolute) (:bottom 16) (:right 8) (:border-radius |8px) (:opacity 0.8) (:transition-duration |200ms) (:opacity 0.5)
              |$0:hover $ {} $ :opacity 0.7
          :schema $ quote String
        'offline-style $ %{} 'CodeEntry
          :doc "|Composes the heterogeneous offline page style before defstyle expansion."
          :code $ quote $ def offline-style
            merge-styles ui/global ui/fullscreen ui/column-dispersive $ {} $ :background-color (:theme config/site)
          :schema $ quote $ Map Tag respo-ui.schema/StyleValue
        'style-body $ %{} 'CodeEntry
          :code $ quote $ def style-body
            {} $ :padding "|8px 16px"
          :schema $ quote $ Map Tag String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.container $ :require
          hsl.core :refer $ hsl
          respo-ui.core :as ui
          respo-ui.css :as css
          respo.css :refer $ defstyle
          respo.core :refer $ defcomp <> >> div span button
          respo.comp.inspect :refer $ comp-inspect
          respo.comp.space :refer $ =<
          app.comp.navigation :refer $ comp-navigation
          app.comp.profile :refer $ comp-profile
          app.comp.login :refer $ comp-login
          respo-message.comp.messages :refer $ comp-messages
          cumulo-reel.comp.reel :refer $ comp-reel
          app.config :refer $ dev?
          app.schema :as schema
          app.comp.overview :refer $ comp-overview
          app.config :as config
          app.comp.history :refer $ comp-history
          app.comp.notes-page :refer $ comp-notes-page
          app.style :refer $ merge-styles
    'app.comp.history $ %{} 'FileEntry
      :defs $ {}
        'comp-done-task $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-done-task (states task) (schema/assert-map! states)
            let
                cursor $ match (get states :cursor)
                  (:some value)
                    decode-map-as value $ List app.schema/StateKey
                  (:none)
                    decode-map-as None $ List app.schema/StateKey
                default-state $ assoc
                  assert-type ({}) (Map schema/DataValue schema/DataValue)
                  , :show-menu? false
                state $ match (get states :data)
                  (:some value)
                    match value
                      (Bool b)
                        if b
                          decode-map-as value $ Map schema/DataValue schema/DataValue
                          , default-state
                      (Option o)
                        match o
                          (:none) default-state
                          (:some _)
                            decode-map-as value $ Map schema/DataValue schema/DataValue
                      _ $ decode-map-as value $ Map schema/DataValue schema/DataValue
                  (:none) default-state
                finished-time $ :finished-time task
                task-id $ :id task
                show-menu? $ match (get state :show-menu?)
                  (:some v)
                    match v
                      (Bool b) b
                      _ false
                  (:none) false
              div
                {} (:class-name css-done-task)
                  :style $ merge-styles
                    {} $ :padding "|4px 8px"
                    if show-menu?
                      {} $ :background-color $ hsl 0 0 94
                      {}
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/Op :states cursor $ assoc state :show-menu? true
                <> (format-timestamp finished-time |HH:mm)
                  {} (:min-width 32)
                    :color $ hsl 0 0 80
                    :font-size 12
                    :display :inline-block
                respo.comp.space/space-x 4
                span
                  {} $ :style $ merge-styles ui/flex
                    {} $ :line-height |24px
                  <> $ :text task
                comp-modal-menu
                  {} (:title |Operations)
                    :style $ {} $ :width 320
                    :items $ [] $ respo-alerts.schema/MenuItem :item :put-back "|Put back"
                  , show-menu?
                    fn (d!)
                      fn-type $ Fn
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      d! $ app.schema/Op :states cursor $ assoc state :show-menu? false
                    fn (item d!)
                      fn-type $ Fn (JsNullish respo-alerts.schema/MenuItem)
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      d! $ app.schema/Op :states cursor $ assoc state :show-menu? false
                      match (js-nullish->option item)
                        (:none) &unit
                        (:some menu-item)
                          match menu-item $
                            :item action _label
                            match action
                              (Tag k)
                                when (= :put-back k)
                                  d! $ app.schema/Op :task/put-back task-id
                              _ &unit
                      , &unit
          :schema $ quote $ Fn respo.schema/States schema/FinishedTaskView (-> respo.schema/Component) (:features :js-ffi)
          :tests $ []
            %{} 'TestEntry (:name |accepts-tag-string-number-state-branches)
              :code $ quote $ let
                  task $ schema/FinishedTaskView :id |task-1 :text |Done :finished-time 1735689600000
                  root $ assoc
                    assoc
                      assoc
                        assoc
                          assert-type ({}) respo.schema/States
                          , :cursor $ [] :root
                        , :panel $ {} $ :data ({})
                      , |task-1 $ {} $ :data ({})
                    , 7 $ {}
                      :data $ {}
                  tag-branch $ >> root :panel
                  string-branch $ >> root |task-1
                  number-branch $ >> root 7
                assert= :comp-done-task $ :name $ comp-done-task tag-branch task
                assert= :comp-done-task $ :name $ comp-done-task string-branch task
                assert= :comp-done-task $ :name $ comp-done-task number-branch task
                assert= ([] :root :panel)
                  .unwrap $ &map:get tag-branch :cursor
                assert= ([] :root |task-1)
                  .unwrap $ &map:get string-branch :cursor
                assert= ([] :root 7)
                  .unwrap $ &map:get number-branch :cursor
                assert= ([] :root)
                  .unwrap $ calcit.core/get root :cursor
              :tags $ #{} :js
            %{} 'TestEntry (:name |click-preserves-state-and-mixed-cursor)
              :code $ quote $ let
                  cursor $ append
                    append
                      append
                        assert-type ([]) (List respo.schema/StateValue)
                        , :panel
                      , |task-1
                    , 7
                  state $ assoc
                    assoc
                      assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                      , :show-menu? false
                    , |extra |preserved
                  task $ schema/FinishedTaskView :id |task-1 :text |Done :finished-time 1735689600000
                  component $ comp-done-task
                    assoc
                      assoc
                        assert-type ({}) respo.schema/States
                        , :cursor cursor
                      , :data state
                    , task
                  tree $ match
                    .unwrap $ :tree component
                    (:element value) value
                    (:component _) (raise |Expected-task-element)
                  click $ .unwrap $ js-nullish->option
                    .unwrap $ .get (:event tree) :click
                  calls $ ref 0
                  dispatch! $ fn (op)
                    fn-type $ Fn schema/Op $ -> Unit
                    match op
                      (:states path payload)
                        do (assert= cursor path)
                          assert= (assoc state :show-menu? true) payload
                      _ $ raise |Expected-state-operation
                    swap! calls inc
                    , &unit
                click
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  , dispatch!
                assert= 1 @calls
                assert= false $ .unwrap $ calcit.core/get state :show-menu?
              :tags $ #{} :js :task-state-contract
            %{} 'TestEntry (:name |rejects-invalid-state-containers)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  let
                      task $ schema/FinishedTaskView :id |task-1 :text |Done :finished-time 1735689600000
                    assert= true $ match
                      try-js $ do
                        comp-done-task
                          assoc
                            assoc
                              assert-type ({}) respo.schema/States
                              , :cursor $ assert-type ([]) (List respo.schema/StateValue)
                            , :data 7
                          , task
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        comp-done-task
                          assoc
                            assoc
                              assert-type ({}) respo.schema/States
                              , :cursor |invalid
                            , :data $ {} $ :show-menu? false
                          , task
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                  , &unit
              :tags $ #{} :js :task-state-contract
            %{} 'TestEntry (:name |clear-closes-without-changing-task)
              :code $ quote $ let
                  cursor $ append
                    append
                      append
                        assert-type ([]) (List respo.schema/StateValue)
                        , :panel
                      , |task-1
                    , 7
                  state $ assoc
                    assoc
                      assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                      , :show-menu? true
                    , |extra |preserved
                  states $ assoc
                    assoc
                      assert-type ({}) respo.schema/States
                      , :cursor cursor
                    , :data state
                  element $ fn (node)
                    fn-type $ Fn respo.schema/RenderNode $ -> respo.schema/Element
                    match node
                      (:element value) value
                      (:component _) (raise |Expected-element)
                  child $ fn (parent index)
                    fn-type $ Fn respo.schema/Element Number $ -> respo.schema/RenderNode
                    .unwrap $ :node $ .unwrap
                      nth (:children parent) index
                  root $ element $ .unwrap
                    :tree $ comp-done-task states $ schema/FinishedTaskView :id |task-1 :text |Done :finished-time 1735689600000
                  menu $ match (child root 3)
                    (:component value) value
                    (:element _) (raise |Expected-menu-component)
                  menu-root $ element $ .unwrap (:tree menu)
                  backdrop $ element $ child menu-root 0
                  card $ element $ child backdrop 0
                  header $ element $ child card 0
                  button $ element $ child header 2
                  click $ .unwrap $ js-nullish->option
                    .unwrap $ .get (:event button) :click
                  calls $ ref 0
                  dispatch! $ fn (operation)
                    fn-type $ Fn schema/Op $ -> Unit
                    match operation
                      (:states path payload)
                        do (assert= cursor path)
                          assert= (assoc state :show-menu? false) payload
                      _ $ raise |Unexpected-menu-operation
                    swap! calls inc
                    , &unit
                click
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  , dispatch!
                assert= 1 @calls
                assert= true $ .unwrap $ calcit.core/get state :show-menu?
              :tags $ #{} :js :menu-contract
            %{} 'TestEntry (:name |selection-dispatches-action-and-closes)
              :code $ quote $ let
                  cursor $ append
                    append
                      append
                        assert-type ([]) (List respo.schema/StateValue)
                        , :panel
                      , |task-1
                    , 7
                  state $ assoc
                    assoc
                      assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                      , :show-menu? true
                    , |extra |preserved
                  states $ assoc
                    assoc
                      assert-type ({}) respo.schema/States
                      , :cursor cursor
                    , :data state
                  element $ fn (node)
                    fn-type $ Fn respo.schema/RenderNode $ -> respo.schema/Element
                    match node
                      (:element value) value
                      (:component _) (raise |Expected-element)
                  child $ fn (parent index)
                    fn-type $ Fn respo.schema/Element Number $ -> respo.schema/RenderNode
                    .unwrap $ :node $ .unwrap
                      nth (:children parent) index
                  root $ element $ .unwrap
                    :tree $ comp-done-task states $ schema/FinishedTaskView :id |task-1 :text |Done :finished-time 1735689600000
                  menu $ match (child root 3)
                    (:component value) value
                    (:element _) (raise |Expected-menu-component)
                  menu-root $ element $ .unwrap (:tree menu)
                  backdrop $ element $ child menu-root 0
                  card $ element $ child backdrop 0
                  header $ element $ child card 0
                  button $ element $ child
                    element $ child card 1
                    , 0
                  click $ .unwrap $ js-nullish->option
                    .unwrap $ .get (:event button) :click
                  calls $ ref 0
                  dispatch! $ fn (operation)
                    fn-type $ Fn schema/Op $ -> Unit
                    match operation
                      (:states path payload)
                        do (assert= cursor path)
                          assert= (assoc state :show-menu? false) payload
                      (:task/put-back id) (assert= |task-1 id)
                      _ $ raise |Unexpected-menu-operation
                    swap! calls inc
                    , &unit
                click
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  , dispatch!
                assert= 2 @calls
                assert= true $ .unwrap $ calcit.core/get state :show-menu?
              :tags $ #{} :js :menu-contract
            %{} 'TestEntry (:name |preserves-absent-nil-and-false-state-default)
              :code $ quote $ let
                  task $ schema/FinishedTaskView :id |task-1 :text |Done :finished-time 1735689600000
                  base $ assoc
                    assert-type ({}) respo.schema/States
                    , :cursor $ assert-type ([]) (List respo.schema/StateValue)
                assert= :comp-done-task $ :name $ comp-done-task base task
                assert= :comp-done-task $ :name $ comp-done-task (assoc base :data None) task
                assert= :comp-done-task $ :name $ comp-done-task (assoc base :data false) task
              :tags $ #{} :js :task-state-contract
        'comp-history $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-history (states data finished-tasks)
            let
                route $ decode-map-as
                  .filter-kv data $ fn (key value)
                    or (= key :year) (= key :week)
                  , 'app.schema/HistoryRouteView
                year $ :year route
                week $ :week route
              div
                {} (:class-name css/flex)
                  :style $ {} (:padding "|16px 16px") (:overflow :auto)
                div
                  {} $ :style $ {} (:max-width 800) (:margin :auto)
                  div
                    {} (:class-name css/row-parted)
                      :style $ {} $ :margin "|8px 0"
                    <> (str "|Histories of " week "|th week in " year)
                      {} (:font-family ui/font-fancy) (:font-size 16)
                        :color $ hsl 0 0 50
                    div
                      {} $ :class-name css/row
                      comp-icon :arrow-left
                        {} (:font-size 16)
                          :color $ hsl 200 80 80
                          :cursor :pointer
                        fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :state
                          d! $ schema/route-operation $ let
                              change-year? $ <= week 1
                              y $ if change-year? (dec year) year
                              w $ if change-year? 53 $ dec week
                              bounds $ week-bounds y w
                            schema/Route :history $ schema/HistoryRoute :year y :week w :start (:start bounds) :end $ :end bounds
                      respo.comp.space/space-x 8
                      comp-icon :arrow-right
                        {} (:font-size 16)
                          :color $ hsl 200 80 80
                          :cursor :pointer
                        fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :state
                          d! $ schema/route-operation $ let
                              change-year? $ >= week 53
                              y $ if change-year? (inc year) year
                              w $ if change-year? 1 $ inc week
                              bounds $ week-bounds y w
                            schema/Route :history $ schema/HistoryRoute :year y :week w :start (:start bounds) :end $ :end bounds
                  if (empty? finished-tasks)
                    div
                      {} (:class-name css/center)
                        :style $ {} $ :height 80
                      <> "|No tasks." $ {} (:font-family ui/font-fancy)
                        :color $ hsl 0 0 80
                    let
                        grouped-tasks $ history-task-groups finished-tasks
                      list-> ({})
                        -> grouped-tasks (&map:keys) (&set:to-list)
                          sort $ fn (x y)
                            &compare
                              .unwrap-or (first y) |
                              .unwrap-or (first x) |
                          map $ fn (date-string)
                            let
                                task-list $ .unwrap $ get grouped-tasks date-string
                              [] date-string $ div
                                {} (:class-name css/column)
                                  :style $ {} $ :margin-top 16
                                let
                                    labels $ date-labels date-string
                                  div
                                    {} $ :class-name css/row-parted
                                    span
                                      {} $ :class-name css/font-fancy
                                      <> $ :weekday labels
                                      respo.comp.space/space-x 12
                                      <> $ :month-day labels
                                respo.comp.space/space-y 4
                                list-> ({})
                                  -> task-list (sort-finished-tasks)
                                    map $ fn (task)
                                      [] (:id task)
                                        comp-done-task
                                          >> states $ :id task
                                          , task
          :schema $ quote $ Fn (Map StateKey StateVal) (Map Tag RouteVal)
            Map String $ Map Tag TaskVal
            -> respo.schema/Component
            :generics StateKey StateVal RouteVal TaskVal
          :tests $ []
            %{} 'TestEntry (:name |route-preserves-zero-and-extra-fields)
              :code $ quote $ let
                  data $ {} (:year 2026) (:week 0) (:extra 7)
                  component $ comp-history
                    {} $ :cursor $ [] :history |panel 7
                    , data $ {}
                assert= :comp-history $ :name component
                assert= (Some 0) (get data :week)
                assert= (Some 7) (get data :extra)
              :tags $ #{} :history-route-contract :js
            %{} 'TestEntry (:name |route-rejects-missing-year)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      comp-history
                        {} $ :cursor $ []
                        {} $ :week 0
                        {}
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message)
                      and (starts-with? message "|decode-map-as failed") (.includes? message |year)
                  , &unit
              :tags $ #{} :history-route-contract :js
            %{} 'TestEntry (:name |route-rejects-missing-week)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      comp-history
                        {} $ :cursor $ []
                        {} $ :year 2026
                        {}
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message)
                      and (starts-with? message "|decode-map-as failed") (.includes? message |week)
                  , &unit
              :tags $ #{} :history-route-contract :js
            %{} 'TestEntry (:name |route-rejects-nonnumeric-fields)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :js-ffi)
                  let
                      rejects? $ fn (data)
                        fn-type $ Fn (Map Tag Dynamic) (-> Bool) (:features :js-ffi)
                        match
                          try-js $ do
                            comp-history
                              {} $ :cursor $ []
                              , data $ {}
                            , false
                          (:ok __try_ok) __try_ok
                          (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ rejects? $ {} (:year nil) (:week 0)
                    assert= true $ rejects? $ {} (:year false) (:week 0)
                    assert= true $ rejects? $ {} (:year |2026) (:week 0)
                    assert= true $ rejects? $ {} (:year 2026) (:week nil)
                    assert= true $ rejects? $ {} (:year 2026) (:week false)
                    assert= true $ rejects? $ {} (:year 2026) (:week |0)
                  , &unit
              :tags $ #{} :history-route-contract :js
        'css-done-task $ %{} 'CodeEntry
          :code $ quote $ defstyle css-done-task
            {}
              |$0 $ {} $ :transition-duration |200ms
              |$0:hover $ {} $ :background-color
                hsl 0 0 80 $ Some 0.2
          :schema $ quote String
        'history-task-groups $ %{} 'CodeEntry
          :code $ quote $ defn history-task-groups (finished-tasks)
            -> finished-tasks (&map:vals)
              map $ fn (raw)
                match (schema/decode-finished-task-view raw)
                  (:ok task) task
                  (:err message) (raise message)
              group-by $ fn (task)
                format-timestamp (:finished-time task) |YYYY-MM-DD
          :schema $ quote $ Fn
            Map String $ Map Tag V
            -> $ Map String $ List schema/FinishedTaskView
            :generics V
          :tests $ []
            %{} 'TestEntry (:name |groups-validated-tasks-by-day)
              :code $ quote $ let
                  first-time 1735732800000
                  second-time $ + first-time 3600000
                  other-time $ + first-time 86400000
                  first-view $ schema/FinishedTaskView :id |first :text |First :finished-time first-time
                  second-view $ schema/FinishedTaskView :id |second :text |Second :finished-time second-time
                  other-view $ schema/FinishedTaskView :id |other :text |Other :finished-time other-time
                  groups $ history-task-groups $ {}
                    |first $ {} (:id |first) (:text |First) (:finished-time first-time) (:extra |ignored)
                    |second $ {} (:id |second) (:text |Second) (:finished-time second-time)
                    |other $ {} (:id |other) (:text |Other) (:finished-time other-time)
                  same-day $ .unwrap $ get groups (format-timestamp first-time |YYYY-MM-DD)
                  other-day $ .unwrap $ get groups (format-timestamp other-time |YYYY-MM-DD)
                assert= 2 $ count groups
                assert= ([] second-view first-view) (sort-finished-tasks same-day)
                assert= ([] other-view) other-day
                assert= ({})
                  history-task-groups $ {}
              :tags $ #{} :history-view-contract :js
            %{} 'TestEntry (:name |rejects-invalid-history-at-entry)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      history-task-groups $ {} $ |bad
                        {} (:id |bad) (:text |Bad) (:finished-time nil)
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message) (starts-with? message "|decode-map-as failed at $.finished-time:")
                  , &unit
              :tags $ #{} :history-view-contract :js
        'sort-finished-tasks $ %{} 'CodeEntry
          :code $ quote $ defn sort-finished-tasks (tasks)
            &list:sort-by tasks $ fn (task)
              negate $ :finished-time task
          :schema $ quote $ Fn (List schema/FinishedTaskView)
            -> $ List schema/FinishedTaskView
          :tests $ [] $ %{} 'TestEntry (:name |orders-newest-first)
            :code $ quote $ let
                earlier $ schema/FinishedTaskView :id |earlier :text |Earlier :finished-time 100
                later $ schema/FinishedTaskView :id |later :text |Later :finished-time 200
                empty-tasks $ slice ([] earlier later) 0 $ Some 0
              assert= ([] later earlier)
                sort-finished-tasks $ [] earlier later
              assert= empty-tasks $ sort-finished-tasks empty-tasks
            :tags $ #{} :client :history-view-contract
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.history $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo-ui.css :as css
          respo.css :refer $ defstyle
          respo.comp.space :refer $ =<
          respo.core :refer $ defcomp <> >> list-> span div
          app.config :as config
          respo-alerts.core :refer $ comp-modal-menu
          |dayjs :default dayjs
          feather.core :refer $ comp-icon
          app.style :refer $ merge-styles
          app.comp.navigation :refer $ format-timestamp decode-timestamp week-bounds date-labels
          app.schema :as schema
    'app.comp.login $ %{} 'FileEntry
      :defs $ {}
        'comp-login $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-login (states) (schema/assert-map! states)
            let
                cursor $ match (get states :cursor)
                  (:some raw-cursor)
                    match
                      try-decode-map-as raw-cursor $ List app.schema/StateKey
                      (:ok cursor) cursor
                      (:err _) (raise |Expected-state-cursor-List)
                  (:none) (raise |Expected-state-cursor-List)
                state $ match (get states :data)
                  (:some value)
                    match value
                      (Bool b)
                        if b
                          decode-map-as value $ Map Tag String
                          , initial-state
                      (Option o)
                        match o
                          (:none) initial-state
                          (:some _)
                            decode-map-as value $ Map Tag String
                      _ $ decode-map-as value $ Map Tag String
                  (:none) initial-state
                credentials $ decode-map-as
                  .filter-kv state $ fn (key value)
                    or (= key :username) (= key :password)
                  , 'app.schema/LoginState
              div
                {} $ :style $ style/merge-styles ui/flex ui/center
                div ({})
                  div
                    {} $ :style $ {}
                    div ({})
                      input $ {} (:placeholder |Username)
                        :value $ :username credentials
                        :style ui/input
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op $ -> Unit
                            -> Unit
                          d! $ schema/Op :states cursor $ assoc state :username
                            str $ :value e
                    respo.comp.space/space-y 8
                    div ({})
                      input $ {} (:placeholder |Password)
                        :value $ :password credentials
                        :style ui/input
                        :on-input $ fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op $ -> Unit
                            -> Unit
                          d! $ schema/Op :states cursor $ assoc state :password
                            str $ :value e
                  respo.comp.space/space-y 8
                  div
                    {} $ :style $ {} (:text-align :right)
                    span $ {} (:inner-text "|Sign up")
                      :style $ merge style/link
                      :on-click $ on-submit (:username credentials) (:password credentials) true
                    respo.comp.space/space-x 8
                    span $ {} (:inner-text "|Log in")
                      :style $ merge style/link
                      :on-click $ on-submit (:username credentials) (:password credentials) false
          :schema $ quote $ Fn respo.schema/States (-> respo.schema/Component)
          :tests $ []
            %{} 'TestEntry (:name |mixed-cursor-input-tree)
              :code $ quote $ let
                  component $ comp-login $ assoc
                    assoc
                      assert-type ({}) respo.schema/States
                      , :cursor $ append
                        append
                          append
                            assert-type ([]) (List respo.schema/StateValue)
                            , :login
                          , |panel
                        , 7
                    , :data
                      assoc
                        assoc
                          assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                          , :username |existing-user
                        , :password |existing-password
                  tree $ match
                    .unwrap $ :tree component
                    (:element element) element
                    (:component _) (raise |Expected-login-element)
                assert= :div $ :name tree
                assert= 1 $ .len $ :children tree
              :tags $ #{} :js :login-input-contract
            %{} 'TestEntry
              :name |required-fields-allow-empty-strings-and-extra-state
              :code $ quote $ let
                  state $ assoc
                    assoc
                      assoc
                        assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                        , :username |
                      , :password |
                    , :extra |preserved
                  component $ comp-login $ assoc
                    assoc
                      assert-type ({}) respo.schema/States
                      , :cursor $ append
                        append
                          append
                            assert-type ([]) (List respo.schema/StateValue)
                            , :login
                          , |panel
                        , 7
                    , :data state
                assert= :div $ :name $ match
                  .unwrap $ :tree component
                  (:element element) element
                  (:component _) (raise |Expected-component-element)
                assert= (Some |preserved) (get state :extra)
              :tags $ #{} :js :login-required-contract
            %{} 'TestEntry (:name |required-fields-reject-missing-username)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      comp-login $ assoc
                        assoc
                          assert-type ({}) respo.schema/States
                          , :cursor $ append
                            append
                              append
                                assert-type ([]) (List respo.schema/StateValue)
                                , :login
                              , |panel
                            , 7
                        , :data $ assoc
                          assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                          , :password |password
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message)
                      and (starts-with? message "|decode-map-as failed") (.includes? message |username)
                  , &unit
              :tags $ #{} :js :login-required-contract
            %{} 'TestEntry (:name |required-fields-reject-missing-password)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      comp-login $ assoc
                        assoc
                          assert-type ({}) respo.schema/States
                          , :cursor $ append
                            append
                              append
                                assert-type ([]) (List respo.schema/StateValue)
                                , :login
                              , |panel
                            , 7
                        , :data $ assoc
                          assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                          , :username |user
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message)
                      and (starts-with? message "|decode-map-as failed") (.includes? message |password)
                  , &unit
              :tags $ #{} :js :login-required-contract
            %{} 'TestEntry (:name |required-fields-reject-invalid-values)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  do
                    assert= true $ match
                      try-js $ do
                        comp-login $ assoc
                          assoc
                            assert-type ({}) respo.schema/States
                            , :cursor $ append
                              append
                                append
                                  assert-type ([]) (List respo.schema/StateValue)
                                  , :login
                                , |panel
                              , 7
                          , :data $ assoc
                            assoc
                              assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                              , :username None
                            , :password |password
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        comp-login $ assoc
                          assoc
                            assert-type ({}) respo.schema/States
                            , :cursor $ append
                              append
                                append
                                  assert-type ([]) (List respo.schema/StateValue)
                                  , :login
                                , |panel
                              , 7
                          , :data $ assoc
                            assoc
                              assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                              , :username 7
                            , :password |password
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        comp-login $ assoc
                          assoc
                            assert-type ({}) respo.schema/States
                            , :cursor $ append
                              append
                                append
                                  assert-type ([]) (List respo.schema/StateValue)
                                  , :login
                                , |panel
                              , 7
                          , :data $ assoc
                            assoc
                              assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                              , :username false
                            , :password |password
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        comp-login $ assoc
                          assoc
                            assert-type ({}) respo.schema/States
                            , :cursor $ append
                              append
                                append
                                  assert-type ([]) (List respo.schema/StateValue)
                                  , :login
                                , |panel
                              , 7
                          , :data $ assoc
                            assoc
                              assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                              , :username |user
                            , :password None
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        comp-login $ assoc
                          assoc
                            assert-type ({}) respo.schema/States
                            , :cursor $ append
                              append
                                append
                                  assert-type ([]) (List respo.schema/StateValue)
                                  , :login
                                , |panel
                              , 7
                          , :data $ assoc
                            assoc
                              assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                              , :username |user
                            , :password 7
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        comp-login $ assoc
                          assoc
                            assert-type ({}) respo.schema/States
                            , :cursor $ append
                              append
                                append
                                  assert-type ([]) (List respo.schema/StateValue)
                                  , :login
                                , |panel
                              , 7
                          , :data $ assoc
                            assoc
                              assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                              , :username |user
                            , :password false
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                  , &unit
              :tags $ #{} :js :login-required-contract
            %{} 'TestEntry (:name |input-values-preserve-stringification-and-state)
              :code $ quote $ let
                  cursor $ append
                    append
                      append
                        assert-type ([]) (List respo.schema/StateValue)
                        , :login
                      , |panel
                    , 7
                  state $ assoc
                    assoc
                      assoc
                        assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                        , :username |existing-user
                      , :password |existing-password
                    , :extra |preserved
                  element $ fn (node)
                    fn-type $ Fn respo.schema/RenderNode $ -> respo.schema/Element
                    match node
                      (:element value) value
                      (:component _) (raise |Expected-login-element)
                  child $ fn (parent index)
                    fn-type $ Fn respo.schema/Element Number $ -> respo.schema/RenderNode
                    .unwrap $ :node $ .unwrap
                      nth (:children parent) index
                  mk-nil-value $ fn ()
                    fn-type $ Fn
                      -> $ JsNullish respo.schema/AttrValue
                      :features :js-ffi
                    , nil
                  root $ element $ .unwrap
                    :tree $ comp-login $ assoc
                      assoc
                        assert-type ({}) respo.schema/States
                        , :cursor cursor
                      , :data state
                  outer $ element $ child root 0
                  content $ element $ child outer 0
                  username $ element $ child
                    element $ child content 0
                    , 0
                  password $ element $ child
                    element $ child content 2
                    , 0
                  check-input! $ fn (input event field expected)
                    fn-type $ Fn respo.schema/Element respo.schema/RespoEvent Tag String $ -> Unit
                    let
                        handler $ .unwrap $ js-nullish->option
                          .unwrap $ .get (:event input) :input
                        calls $ ref 0
                        dispatch! $ fn (operation)
                          fn-type $ Fn schema/Op $ -> Unit
                          match operation
                            (:states path payload)
                              do (assert= cursor path)
                                assert= (assoc state field expected) payload
                            _ $ raise |Expected-login-state-operation
                          swap! calls inc
                          , &unit
                      handler event dispatch!
                      assert= 1 @calls
                check-input! username
                  (fn () (fn-type (Fn (-> respo.schema/RespoEvent) (:features :js-ffi))) (respo.util.format/event->edn (js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent)))
                  , :username $ str $ mk-nil-value
                check-input! username
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value $ mk-nil-value
                  , :username $ str $ mk-nil-value
                check-input! username
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value false
                  , :username $ str false
                check-input! username
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value 0
                  , :username $ str 0
                check-input! username
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value |
                  , :username $ str |
                check-input! username
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value |changed
                  , :username $ str |changed
                check-input! password
                  (fn () (fn-type (Fn (-> respo.schema/RespoEvent) (:features :js-ffi))) (respo.util.format/event->edn (js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent)))
                  , :password $ str $ mk-nil-value
                check-input! password
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value $ mk-nil-value
                  , :password $ str $ mk-nil-value
                check-input! password
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value false
                  , :password $ str false
                check-input! password
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value 0
                  , :password $ str 0
                check-input! password
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value |
                  , :password $ str |
                check-input! password
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :value |changed
                  , :password $ str |changed
                assert= |existing-user $ .unwrap $ get state :username
                assert= |existing-password $ .unwrap $ get state :password
              :tags $ #{} :js :login-value-contract
        'initial-state $ %{} 'CodeEntry
          :code $ quote $ def initial-state
            {} (:username |) (:password |)
          :schema $ quote $ Map Tag String
        'on-submit $ %{} 'CodeEntry
          :code $ quote $ defn on-submit (username password signup?)
            fn (_event dispatch!)
              dispatch! $ if signup?
                schema/Op :user/sign-up $ [] username password
                schema/Op :user/log-in $ [] username password
              storage-set! (:storage-key config/site)
                format-cirru-edn $ [] username password
          :schema $ quote $ Fn String String Bool
            -> $ Fn respo.schema/RespoEvent
              Fn schema/Op $ -> Unit
              -> Unit
          :tests $ []
            %{} 'TestEntry (:name |login-dispatch-once)
              :code $ quote $ let
                  calls $ ref 0
                  handler $ on-submit |type-test-user |type-test-password false
                  event $
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  dispatch! $ fn (op)
                    fn-type $ Fn schema/Op $ -> Unit
                    assert=
                      schema/Op :user/log-in $ [] |type-test-user |type-test-password
                      , op
                    reset! calls $ inc @calls
                    , &unit
                assert= 0 @calls
                assert= &unit $ handler event dispatch!
                assert= 1 @calls
              :tags $ #{} :js :login-contract
            %{} 'TestEntry (:name |signup-dispatch-once)
              :code $ quote $ let
                  calls $ ref 0
                  handler $ on-submit |type-test-user |type-test-password true
                  event $
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  dispatch! $ fn (op)
                    fn-type $ Fn schema/Op $ -> Unit
                    assert=
                      schema/Op :user/sign-up $ [] |type-test-user |type-test-password
                      , op
                    reset! calls $ inc @calls
                    , &unit
                assert= 0 @calls
                assert= &unit $ handler event dispatch!
                assert= 1 @calls
              :tags $ #{} :js :login-contract
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.login $ :require
          respo.core :refer $ defcomp <> div input button span
          respo.comp.space :refer $ =<
          respo.comp.inspect :refer $ comp-inspect
          respo-ui.core :as ui
          app.schema :as schema
          app.style :as style
          app.config :as config
          js-ffi.browser :refer $ storage-set!
    'app.comp.navigation $ %{} 'FileEntry
      :defs $ {}
        'DateLabels $ %{} 'CodeEntry
          :code $ quote $ defstruct DateLabels (:weekday String) (:month-day String) (:week Number)
          :schema $ quote StructDef
        'DayjsHost $ %{} 'CodeEntry
          :code $ quote $ deftrait DayjsHost
            .month $ Fn app.comp.navigation/DayjsHost $ -> Number
            .year $ Fn app.comp.navigation/DayjsHost $ -> Number
            .week $ Fn app.comp.navigation/DayjsHost $ -> Number
            .with-year $ Fn app.comp.navigation/DayjsHost Number $ -> app.comp.navigation/DayjsHost
            .with-week $ Fn app.comp.navigation/DayjsHost Number $ -> app.comp.navigation/DayjsHost
            .start-of $ Fn app.comp.navigation/DayjsHost String $ -> app.comp.navigation/DayjsHost
            .end-of $ Fn app.comp.navigation/DayjsHost String $ -> app.comp.navigation/DayjsHost
            .format $ Fn app.comp.navigation/DayjsHost String $ -> String
            .valid? $ Fn app.comp.navigation/DayjsHost $ -> Bool
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:end-of |endOf) (:start-of |startOf) (:valid? |isValid) (:with-week |week) (:with-year |year)
          :schema $ quote Trait
        'WeekBounds $ %{} 'CodeEntry
          :code $ quote $ defstruct WeekBounds (:start String) (:end String)
          :schema $ quote StructDef
        'comp-navigation $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-navigation (logged-in? count-members page)
            div
              {} $ :class-name css-navbar
              div
                {} (:class-name css/row-parted)
                  :style $ {} (:max-width 840) (:width |100%) (:margin :auto)
                div
                  {} $ :class-name css/row-center
                  render-entry |Timegrass
                    fn () $ schema/Route :home
                    = page :home
                  respo.comp.space/space-x 16
                  render-entry |Finished current-history-route $ = page :history
                  respo.comp.space/space-x 16
                  render-entry |Notes current-notes-route $ = page :notes
                div
                  {}
                    :style $ {} (:cursor |pointer) (:user-select :none)
                    :tab-index 0
                    :on-click $ fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      d! $ schema/Op :router/change $ schema/Route :profile
                  <> $ if logged-in? |Me |Guest
                  respo.comp.space/space-x 8
                  <> $ member-count-text count-members
          :schema $ quote $ Fn Bool (Option Number) Tag (-> respo.schema/Component)
        'css-entry $ %{} 'CodeEntry
          :code $ quote $ defstyle css-entry
            {}
              |$0 $ {} (:opacity 0.6) (:user-select :none) (:transition-duration |200ms)
              |$0:hover $ {} $ :opacity 0.8
          :schema $ quote String
        'css-navbar $ %{} 'CodeEntry
          :code $ quote $ defstyle css-navbar
            {} $ |$0 $ merge-styles ui/row-center
              {} (:height 48) (:padding "|0 16px") (:font-size 16)
                :border-bottom $ str "|1px solid " $ hsl 0 0 0 (Some 0.1)
                :font-family ui/font-fancy
                :background-color $ :theme config/site
                :color :white
          :schema $ quote String
        'current-history-route $ %{} 'CodeEntry
          :code $ quote $ defn current-history-route ()
            let
                now $
                  js-cast dayjs $ Fn (-> app.comp.navigation/DayjsHost) (:features :js-ffi)
                start-day $ .start-of now |week
                end-day $ .end-of now |week
              schema/Route :history $ schema/HistoryRoute :year (.year now) :week (.week now) :start (.format start-day date-time-format) :end $ .format end-day date-time-format
          :schema $ quote $ Fn (-> schema/Route) (:features :js-ffi)
        'current-notes-route $ %{} 'CodeEntry
          :code $ quote $ defn current-notes-route ()
            let
                now $
                  js-cast dayjs $ Fn (-> app.comp.navigation/DayjsHost) (:features :js-ffi)
              schema/Route :notes $ schema/NotesRoute :year (.year now) :month $ .month now
          :schema $ quote $ Fn (-> schema/Route) (:features :js-ffi)
        'date-labels $ %{} 'CodeEntry
          :code $ quote $ defn date-labels (date-string)
            let
                host $
                  js-cast dayjs $ Fn String (-> app.comp.navigation/DayjsHost) (:features :js-ffi)
                  , date-string
              if (.valid? host)
                DateLabels :weekday (.format host |ddd) :month-day (.format host |MM-DD) :week $ .week host
                raise |Invalid-dayjs-date
          :schema $ quote $ Fn String (-> DateLabels) (:features :js-ffi)
        'date-time-format $ %{} 'CodeEntry
          :code $ quote $ def date-time-format "|YYYY-MM-DDTHH:mm:ss ZZ"
          :schema $ quote String
        'decode-timestamp $ %{} 'CodeEntry
          :code $ quote $ defn decode-timestamp (input) (try-decode-map-as input 'Number)
          :schema $ quote $ Fn Input
            -> $ Result Number String
            :generics Input
          :tests $ []
            %{} 'TestEntry (:name |accepts-number)
              :code $ quote $ assert= true
                result:ok? $ decode-timestamp 1735689600000
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-non-number)
              :code $ quote $ assert= true
                result:err? $ decode-timestamp |invalid
              :tags $ #{} :unit
            %{} 'TestEntry (:name |rejects-nil)
              :code $ quote $ assert= true
                result:err? $ decode-timestamp None
              :tags $ #{} :unit
        'format-timestamp $ %{} 'CodeEntry
          :code $ quote $ defn format-timestamp (timestamp pattern)
            let
                host $
                  js-cast dayjs $ Fn Number (-> app.comp.navigation/DayjsHost) (:features :js-ffi)
                  , timestamp
              if (.valid? host) (.format host pattern) (raise |Invalid-dayjs-timestamp)
          :schema $ quote $ Fn Number String (-> String) (:features :js-ffi)
        'member-count-text $ %{} 'CodeEntry
          :code $ quote $ defn member-count-text (count-members)
            match count-members
              (:some count) (str count)
              (:none) |
          :schema $ quote $ Fn (Option Number) (-> String)
          :tests $ []
            %{} 'TestEntry (:name |guest-count)
              :code $ quote $ assert= | (member-count-text None)
              :tags $ #{} :client
            %{} 'TestEntry (:name |member-count)
              :code $ quote $ assert= |2
                member-count-text $ Some 2
              :tags $ #{} :client
            %{} 'TestEntry (:name |zero-count)
              :code $ quote $ assert= |0
                member-count-text $ Some 0
              :tags $ #{} :client
        'render-entry $ %{} 'CodeEntry
          :code $ quote $ defn render-entry (title get-route highlighted?)
            div
              {} (:class-name css-entry)
                :style $ merge-styles
                  {} $ :cursor :pointer
                  if highlighted?
                    {} $ :opacity 1
                    {}
                :on-click $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/Op (-> Unit) (:features :io :state)
                    -> Unit
                    :features :io :state
                  d! $ schema/Op :router/change $ get-route
                :tab-index 0
              <> title
          :schema $ quote $ Fn String
            Fn $ -> schema/Route
            , Bool (-> respo.schema/Element)
        'week-bounds $ %{} 'CodeEntry
          :code $ quote $ defn week-bounds (year week)
            let
                base $
                  js-cast dayjs $ Fn (-> app.comp.navigation/DayjsHost) (:features :js-ffi)
                year-day $ .with-year base year
                target $ .with-week year-day week
                start $ .start-of target |week
                end $ .end-of target |week
              if
                and (.valid? start) (.valid? end)
                WeekBounds :start (.format start date-time-format) :end $ .format end date-time-format
                raise |Invalid-dayjs-week
          :schema $ quote $ Fn Number Number (-> WeekBounds) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.navigation $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
          respo.css :refer $ defstyle
          respo-ui.css :as css
          respo.comp.space :refer $ =<
          respo.core :refer $ defcomp <> >> span div
          app.config :as config
          respo-alerts.core :refer $ comp-prompt
          |dayjs :default dayjs
          app.style :refer $ merge-styles
          app.schema :as schema
    'app.comp.notes-page $ %{} 'FileEntry
      :defs $ {}
        'comp-note $ %{} 'CodeEntry
          :doc "|Render a legacy note Map. Prompt options retain the old nullable initial-value validation; timestamp validation then precedes visible-text validation, and callback-only IDs are decoded only when the action runs. Do not replace the prompt boundary with an eager String decoder."
          :code $ quote $ defcomp comp-note (states note)
            let
                edit-plugin $ use-prompt-with (>> states :edit)
                  let
                      base $ assert-type ({}) (Map Tag schema/DataValue)
                      common $ -> base (assoc :text "|Update note:") (assoc :multiline? true)
                    match (get note :text)
                      (:some value)
                        assoc common :initial $ decode-map-as value schema/DataValue
                      (:none) (assoc common :initial None)
                  fn (c s) (schema/Op :states c s)
                remove-plugin $ use-confirm-with (>> states :remove)
                  {} $ :text "|Sure to delete note?"
                  fn (c s) (schema/Op :states c s)
                note-time $ match
                  match (calcit.core/get note :time)
                    (:some value) (decode-timestamp value)
                    (:none) (decode-timestamp None)
                  (:ok value) value
                  (:err message) (raise message)
              div
                {}
                  :class-name $ str-spaced css/column css-note
                  :style $ {}
                    :border-top $ str "|1px solid " $ hsl 0 0 94
                    :padding "|4px 8px"
                div
                  {} $ :class-name css/row-parted
                  <> (format-timestamp note-time |HH:mm)
                    {} (:font-family ui/font-fancy)
                      :color $ hsl 0 0 70
                      :font-size 12
                  respo.comp.space/space-x 8
                  div
                    {} $ :class-name css/row-middle
                    comp-icon :edit
                      &{} :font-size 16 :cursor :pointer :color $ hsl 200 80 80
                      fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :state
                        .show edit-plugin d! $ fn (result)
                          fn-type $ Fn String (-> Unit) (:features :io :state)
                          d! $ schema/Op :note/edit $ schema/NoteEdit :id
                            match (calcit.core/get note :id)
                              (:some value) (decode-map-as value 'String)
                              (:none) (decode-map-as None 'String)
                            , :text (decode-map-as result 'String)
                          , &unit
                        , &unit
                    respo.comp.space/space-x 8
                    comp-icon :delete
                      &{} :font-size 16 :cursor :pointer :color $ hsl 10 80 60
                      fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :state
                        .show remove-plugin d! $ fn ()
                          fn-type $ Fn (-> Unit) (:features :io :state)
                          d! $ schema/Op :note/remove $ match (calcit.core/get note :id)
                            (:some value) (decode-map-as value 'String)
                            (:none) (decode-map-as None 'String)
                          , &unit
                <> $ match (calcit.core/get note :text)
                  (:some value) (decode-map-as value 'String)
                  (:none) (decode-map-as None 'String)
                .render edit-plugin
                .render remove-plugin
          :schema $ quote $ Fn (Map StateKey StateVal) (Map Tag NoteVal) (-> respo.schema/Component) (:generics StateKey StateVal NoteVal) (:features :io :state)
          :tests $ []
            %{} 'TestEntry (:name |accepts-tag-string-number-state-branches)
              :code $ quote $ let
                  note $ {} (:id |note-1) (:text |Note) (:time 1735689600000)
                  root $ {}
                    :cursor $ [] :root
                    :panel $ {} $ :data ({})
                    |note-1 $ {} $ :data ({})
                    7 $ {} $ :data ({})
                  tag-branch $ >> root :panel
                  string-branch $ >> root |note-1
                  number-branch $ >> root 7
                assert= :comp-note $ :name $ comp-note tag-branch note
                assert= :comp-note $ :name $ comp-note string-branch note
                assert= :comp-note $ :name $ comp-note number-branch note
                assert= ([] :root :panel)
                  .unwrap $ &map:get tag-branch :cursor
                assert= ([] :root |note-1)
                  .unwrap $ &map:get string-branch :cursor
                assert= ([] :root 7)
                  .unwrap $ &map:get number-branch :cursor
                assert= ([] :root)
                  .unwrap $ calcit.core/get root :cursor
              :tags $ #{} :js
            %{} 'TestEntry (:name |preserves-timestamp-decoder-errors)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  let
                      check-note! $ fn (note expected)
                        fn-type $ Fn (Map Tag Dynamic) String (-> Unit) (:features :io :js-ffi :state)
                        assert= expected $ match
                          try-js $ do
                            comp-note
                              {} $ :cursor $ []
                              , note
                            raise |Expected-timestamp-error
                          (:ok __try_ok) __try_ok
                          (:err message) message
                        , &unit
                      check-value! $ fn (value)
                        fn-type $ Fn Dynamic (-> Unit) (:features :io :js-ffi :state)
                        match (decode-timestamp value)
                          (:err message)
                            check-note!
                              {} (:id |note) (:text |Note) (:time value)
                              , message
                          (:ok _) (raise |Expected-invalid-timestamp)
                        , &unit
                    match (decode-timestamp nil)
                      (:err message)
                        check-note!
                          {} (:id |note) (:text |Note)
                          , message
                      (:ok _) (raise |Expected-missing-timestamp-error)
                    check-value! nil
                    check-value! false
                    check-value! |
                    check-value! :invalid
                    check-value! $ []
                    check-value! $ {}
                  , &unit
              :tags $ #{} :js :option-consumer-contract
            %{} 'TestEntry (:name |preserves-prompt-and-text-validation-order)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  let
                      states $ {} $ :cursor ([])
                      base $ decode-map-as
                        {} (:id |note) (:time 1735689600000)
                        Map Tag Dynamic
                      mk-nil $ fn ()
                        fn-type $ Fn (-> Dynamic) (:features :js-ffi)
                        , nil
                      timestamp-error $ match
                        decode-timestamp $ mk-nil
                        (:err message) message
                        (:ok _) (raise |Expected-timestamp-error)
                      text-error $ match
                        try-js $ decode-map-as (mk-nil) 'String
                        (:ok __try_ok) __try_ok
                        (:err message) message
                    assert= "|respo-alerts expected text at :initial, got: :bool" $ match
                      try-js $ do
                        comp-note states $ assoc
                          assoc base :time $ mk-nil
                          , :text false
                        raise |Expected-prompt-error
                      (:ok __try_ok) __try_ok
                      (:err message) message
                    assert= timestamp-error $ match
                      try-js $ do
                        comp-note states $ assoc base :time $ mk-nil
                        raise |Expected-timestamp-error
                      (:ok __try_ok) __try_ok
                      (:err message) message
                    assert= text-error $ match
                      try-js $ do (comp-note states base) (raise |Expected-text-error)
                      (:ok __try_ok) __try_ok
                      (:err message) message
                    assert= text-error $ match
                      try-js $ do
                        comp-note states $ assoc base :text $ mk-nil
                        raise |Expected-text-error
                      (:ok __try_ok) __try_ok
                      (:err message) message
                  , &unit
              :tags $ #{} :js :option-consumer-contract
        'comp-notes-page $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-notes-page (states notes info)
            let
                route $ decode-map-as
                  .filter-kv info $ fn (key value)
                    or (= key :year) (= key :month)
                  , 'app.schema/NotesRoute
                year $ :year route
                month $ :month route
                add-plugin $ use-prompt-with (>> states :add)
                  {} (:text "|Add note about today's work:") (:multiline? true)
                  fn (c s) (schema/Op :states c s)
              div
                {} (:class-name css/expand)
                  :style $ {} $ :padding 16
                div
                  {} $ :style $ {} (:max-width 800) (:margin :auto)
                  div
                    {} (:class-name css/row-parted)
                      :style $ {} $ :margin "|8px 0"
                    span
                      {} $ :class-name css/row-middle
                      <> |Notes $ {}
                        :color $ hsl 0 0 50
                        :font-family ui/font-fancy
                        :font-size 16
                      respo.comp.space/space-x 16
                      comp-icon :plus
                        &{} :font-size 16 :color (hsl 200 80 80) :cursor :pointer
                        fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :state
                          .show add-plugin d! $ fn (result)
                            fn-type $ Fn String (-> Unit) (:features :io :state)
                            d! $ schema/Op :note/add result
                            , &unit
                          , &unit
                    div
                      {} $ :class-name css/row-middle
                      comp-icon :arrow-left
                        {} (:font-size 16)
                          :color $ hsl 200 80 80
                          :cursor :pointer
                        fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :state
                          d! $ schema/route-operation $ schema/Route :notes
                            if (<= month 0)
                              schema/NotesRoute :year (dec year) :month 11
                              schema/NotesRoute :year year :month $ dec month
                      respo.comp.space/space-x 8
                      comp-icon :arrow-right
                        {} (:font-size 16)
                          :color $ hsl 200 80 80
                          :cursor :pointer
                        fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :state
                          d! $ schema/route-operation $ schema/Route :notes
                            if (>= month 11)
                              schema/NotesRoute :year (inc year) :month 0
                              schema/NotesRoute :year year :month $ inc month
                      respo.comp.space/space-x 8
                      <>
                        str (inc month) "|th month of " year |.
                        {} (:font-family ui/font-fancy)
                          :color $ hsl 0 0 50
                  if (empty? notes)
                    div
                      {} (:class-name css/center)
                        :style $ {} $ :min-height 120
                      <> "|No notes" $ {} (:font-family ui/font-fancy)
                        :color $ hsl 0 0 80
                    let
                        grouped-notes $ -> notes (&map:keys) (&set:to-list)
                          group-by $ fn (note-key)
                            let
                                note $ .unwrap $ calcit.core/get notes note-key
                                note-time $ match
                                  match (calcit.core/get note :time)
                                    (:some value) (decode-timestamp value)
                                    (:none) (decode-timestamp None)
                                  (:ok value) value
                                  (:err message) (raise message)
                              format-timestamp note-time |MM-DD
                      list-> ({})
                        -> grouped-notes (&map:keys) (&set:to-list)
                          sort $ fn (x y) (&compare y x)
                          map $ fn (date)
                            let
                                notes-in-day $ .unwrap $ calcit.core/get grouped-notes date
                              [] date $ div
                                {} $ :style $ {} (:margin-top 16)
                                div
                                  {} (:class-name css/font-fancy)
                                    :style $ {} (:font-size 14) (:font-weight 500)
                                  <> $ :weekday $ app.comp.navigation/date-labels (str year |- date)
                                  respo.comp.space/space-x 12
                                  <> $ str date
                                list->
                                  {} $ :class-name css/column
                                  -> notes-in-day
                                    &list:sort-by $ fn (note-key)
                                      let
                                          note $ .unwrap $ calcit.core/get notes note-key
                                          note-time $ match
                                            match (calcit.core/get note :time)
                                              (:some value) (decode-timestamp value)
                                              (:none) (decode-timestamp None)
                                            (:ok value) value
                                            (:err message) (raise message)
                                        negate note-time
                                    map $ fn (k)
                                      [] k $ comp-note (>> states k)
                                        .unwrap $ calcit.core/get notes k
                  respo.comp.space/space-y 160
                .render add-plugin
          :schema $ quote $ Fn (Map StateKey StateVal)
            Map String $ Map Tag NoteVal
            Map Tag Number
            -> respo.schema/Component
            :generics StateKey StateVal NoteVal
            :features :io :state
          :tests $ []
            %{} 'TestEntry
              :name |required-route-fields-preserve-zero-and-extra-fields
              :code $ quote $ let
                  info $ {} (:year 2026) (:month 0) (:extra 7)
                  component $ comp-notes-page
                    {} $ :cursor $ [] :notes |panel 7
                    {}
                    , info
                assert= :div $ :name $ match
                  .unwrap $ :tree component
                  (:element element) element
                  (:component _) (raise |Expected-component-element)
                assert= (Some 7) (get info :extra)
              :tags $ #{} :js :notes-route-contract
            %{} 'TestEntry (:name |required-route-fields-reject-missing-year)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      comp-notes-page
                        {} $ :cursor $ [] :notes |panel 7
                        {}
                        {} $ :month 0
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message)
                      and (starts-with? message "|decode-map-as failed") (includes? message |year)
                  , &unit
              :tags $ #{} :js :notes-route-contract
            %{} 'TestEntry (:name |required-route-fields-reject-missing-month)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      comp-notes-page
                        {} $ :cursor $ [] :notes |panel 7
                        {}
                        {} $ :year 2026
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message)
                      and (starts-with? message "|decode-map-as failed") (includes? message |month)
                  , &unit
              :tags $ #{} :js :notes-route-contract
        'css-note $ %{} 'CodeEntry
          :code $ quote $ defstyle css-note
            {}
              |$0 $ {} $ :transition-duration |200ms
              |$0:hover $ {} $ :background-color
                hsl 0 0 80 $ Some 0.2
          :schema $ quote String
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.notes-page $ :require
          respo-ui.core :refer $ hsl
          respo.css :refer $ defstyle
          respo-ui.css :as css
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> >> <> span div button a
          respo.comp.space :refer $ =<
          app.config :as config
          feather.core :refer $ comp-i comp-icon
          |dayjs :default dayjs
          app.comp.navigation :refer $ format-timestamp decode-timestamp
          respo-alerts.core :refer $ use-prompt-with use-confirm-with
    'app.comp.overview $ %{} 'FileEntry
      :defs $ {}
        'TaskMenuAction $ %{} 'CodeEntry
          :code $ quote $ defenum TaskMenuAction (:done) (:edit) (:copy) (:remove) (:pend) (:touch) (:unknown)
          :schema $ quote EnumDef
        'comp-global-keydown $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-global-keydown (on-event)
            span $ {} $ :on-keydown on-event
          :schema $ quote $ Fn
            Fn respo.schema/RespoEvent
              Fn schema/Op $ -> Unit
              -> Unit
            -> respo.schema/Component
          :tests $ [] $ %{} 'TestEntry (:name |forwards-event-and-dispatch-once)
            :code $ quote $ let
                calls $ ref 0
                dispatches $ ref 0
                event $ &struct:assoc
                  &struct:assoc
                      fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                    , :key-code 13
                  , :shift? true
                op $ schema/Op :user/log-in $ [] |type-test-user |type-test-password
                handler $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/Op $ -> Unit
                    -> Unit
                  assert= event e
                  reset! calls $ inc @calls
                  d! op
                dispatch! $ fn (received)
                  fn-type $ Fn schema/Op $ -> Unit
                  assert= op received
                  reset! dispatches $ inc @dispatches
                  , &unit
                component $ comp-global-keydown handler
                tree $ match
                  .unwrap $ :tree component
                  (:element element) element
                  (:component _) (raise |Expected-keydown-element)
                keydown $ .unwrap $ js-nullish->option
                  .unwrap $ .get (:event tree) :keydown
              assert= 0 @calls
              assert= 0 @dispatches
              assert= &unit $ keydown event dispatch!
              assert= 1 @calls
              assert= 1 @dispatches
            :tags $ #{} :js :keydown-contract
        'comp-no-tasks $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-no-tasks ()
            div
              {}
                :class-name $ str-spaced css/center css/font-fancy
                :style $ {} $ :color (hsl 0 0 80)
              <> "|No tasks"
          :schema $ quote $ Fn (-> respo.schema/Component)
        'comp-overview $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-overview (states today tasks) (schema/assert-map! states)
            let
                working-tasks $ .filter-kv tasks $ fn (key task)
                  fn-type $ Fn String (Map Tag TaskValue) (-> Bool)
                  not $ match (calcit.core/get task :pending?)
                    (:some value) (decode-map-as value 'Bool)
                    (:none) (decode-map-as None 'Bool)
                pending-tasks $ .filter-kv tasks $ fn (key task)
                  fn-type $ Fn String (Map Tag TaskValue) (-> Bool)
                  match (calcit.core/get task :pending?)
                    (:some value) (decode-map-as value 'Bool)
                    (:none) (decode-map-as None 'Bool)
                create-plugin $ use-prompt-with (>> states :create)
                  {} $ :text "|Create new task:"
                  fn (c s) (schema/Op :states c s)
                cursor $ match (get states :cursor)
                  (:some value)
                    decode-map-as value $ List app.schema/StateKey
                  (:none)
                    decode-map-as None $ List app.schema/StateKey
                state $ let
                    default-state $ assoc
                      assert-type ({}) (Map schema/DataValue schema/DataValue)
                      , :show-later? false
                  match (get states :data)
                    (:some value)
                      match value
                        (Bool b)
                          if b
                            decode-map-as value $ Map schema/DataValue schema/DataValue
                            , default-state
                        (Option o)
                          match o
                            (:none) default-state
                            (:some _)
                              decode-map-as value $ Map schema/DataValue schema/DataValue
                        _ $ decode-map-as value $ Map schema/DataValue schema/DataValue
                    (:none) default-state
                today-labels $ app.comp.navigation/date-labels today
              div
                {} (:class-name css/expand)
                  :style $ {} $ :padding 16
                div
                  {} $ :style $ {} (:max-width 800) (:margin :auto)
                  div
                    {} $ :class-name css/row-parted
                    comp-title |Doing
                      Some $ comp-icon :plus
                        &{} :font-size 14 :color (hsl 200 80 80) :cursor :pointer
                        fn (e d!)
                          fn-type $ Fn respo.schema/RespoEvent
                            Fn schema/Op (-> Unit) (:features :io :state)
                            -> Unit
                            :features :io :state
                          .show create-plugin d! $ fn (result)
                            fn-type $ Fn String (-> Unit) (:features :io :state)
                            d! $ schema/Op :task/create-working result
                            , &unit
                          , &unit
                      assert-type None $ Option $ Fn respo.schema/RespoEvent
                        Fn schema/Op $ -> Unit
                        -> Unit
                    comp-global-keydown $ fn (e d!)
                      when
                        and
                          .unwrap-or
                            js-nullish->option $ :meta? e
                            , false
                          = |i $ .unwrap-or
                            js-nullish->option $ :key e
                            , |
                        .show create-plugin d! $ fn (result)
                          fn-type $ Fn String (-> Unit) (:features :io :state)
                          d! $ schema/Op :task/create-working result
                          , &unit
                      , &unit
                    div
                      {}
                        :class-name $ str-spaced css/row-middle css/font-fancy
                        :style $ {} $ :color (hsl 0 0 60)
                      <> $ :weekday today-labels
                      respo.comp.space/space-x 8
                      <> $ str (:week today-labels) "|th week"
                      respo.comp.space/space-x 16
                      <> today
                  if (empty? working-tasks)
                    assert-type (comp-no-tasks) respo.schema/ChildNode
                    assert-type
                      list-> ({})
                        -> working-tasks (&map:to-list)
                          &list:sort-by $ fn (pair)
                            let[] (_ task) pair $ task-sort-key task
                          &list:map $ fn (pair)
                            let[] (k task) pair $ [] k $ comp-task
                              >> states $ match (calcit.core/get task :id)
                                (:some value) (decode-map-as value 'String)
                                (:none) (decode-map-as None 'String)
                              , task :working
                      , respo.schema/ChildNode
                  if
                    not $ empty? pending-tasks
                    Some $ div ({})
                      comp-title |Later
                        assert-type None $ Option respo.schema/Component
                        Some $ fn (e d!)
                          d! $ schema/Op :states cursor $ assoc state :show-later?
                            not $ match (get state :show-later?)
                              (:some v)
                                match v
                                  (Bool b) b
                                  _ false
                              (:none) false
                          , &unit
                      if
                        match (calcit.core/get state :show-later?)
                          (:some v)
                            match v
                              (Bool b) b
                              _ false
                          (:none) false
                        list-> ({})
                          -> pending-tasks (&map:to-list)
                            &list:sort-by $ fn (pair)
                              let[] (_ task) pair $ task-sort-key task
                            &list:map $ fn (pair)
                              let[] (k task) pair $ [] k $ comp-task
                                >> states $ match (calcit.core/get task :id)
                                  (:some value) (decode-map-as value 'String)
                                  (:none) (decode-map-as None 'String)
                                , task :pending
                        div
                          {}
                            :style $ {} $ :font-size 16
                            :on-click $ fn (e d!)
                              fn-type $ Fn respo.schema/RespoEvent
                                Fn schema/Op (-> Unit) (:features :io :state)
                                -> Unit
                                :features :io :state
                              d! $ app.schema/Op :states cursor $ assoc state :show-later?
                                not $ match (get state :show-later?)
                                  (:some v)
                                    match v
                                      (Bool b) b
                                      _ false
                                  (:none) false
                              , &unit
                          <>
                            str (count pending-tasks) "| future tasks. Click to show."
                            {} (:font-family ui/font-fancy) (:font-weight 300) (:cursor :pointer)
                    , None
                  .render create-plugin
          :schema $ quote $ Fn respo.schema/States String
            Map String $ Map Tag TaskValue
            -> respo.schema/Component
            :generics TaskValue
            :features :io :js-ffi :state
          :tests $ []
            %{} 'TestEntry (:name |keeps-working-and-pending-and-toggle-state)
              :code $ quote $ let
                  cursor $ append
                    append
                      append
                        assert-type ([]) (List respo.schema/StateValue)
                        , :root
                      , |board
                    , 7
                  state $ assoc
                    assoc
                      assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                      , :show-later? true
                    , |extra |preserved
                  states $ assoc
                    assoc
                      assert-type ({}) respo.schema/States
                      , :cursor cursor
                    , :data state
                  tasks $ {}
                    |working $ {} (:id |working) (:text |Working) (:detail |) (:pending? false) (:created-time 100)
                    |pending $ {} (:id |pending) (:text |Pending) (:detail |) (:pending? true) (:created-time 200)
                  element $ fn (node)
                    fn-type $ Fn respo.schema/RenderNode $ -> respo.schema/Element
                    match node
                      (:element value) value
                      (:component _) (raise |Expected-element)
                  child $ fn (parent index)
                    fn-type $ Fn respo.schema/Element Number $ -> respo.schema/RenderNode
                    .unwrap $ :node $ .unwrap
                      nth (:children parent) index
                  root $ element $ .unwrap
                    :tree $ comp-overview states |2026-09-14 tasks
                  content $ element $ child root 0
                  working $ element $ child content 1
                  later $ element $ child content 2
                  pending $ element $ child later 1
                  title $ match (child later 0)
                    (:component value) value
                    (:element _) (raise |Expected-title-component)
                  title-tree $ element $ .unwrap (:tree title)
                  click $ .unwrap $ js-nullish->option
                    .unwrap $ .get (:event title-tree) :click
                  calls $ ref 0
                  dispatch! $ fn (op)
                    fn-type $ Fn schema/Op $ -> Unit
                    match op
                      (:states path payload)
                        do (assert= cursor path)
                          assert= (assoc state :show-later? false) payload
                      _ $ raise |Expected-state-operation
                    swap! calls inc
                    , &unit
                assert= 1 $ count $ :children working
                assert= 1 $ count $ :children pending
                click
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  , dispatch!
                assert= 1 @calls
                assert= true $ .unwrap $ calcit.core/get state :show-later?
              :tags $ #{} :js :overview-state-contract
            %{} 'TestEntry (:name |rejects-invalid-overview-state)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      comp-overview
                        assoc
                          assoc
                            assert-type ({}) respo.schema/States
                            , :cursor $ assert-type ([]) (List respo.schema/StateValue)
                          , :data 7
                        , |2026-09-14 $ {}
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message) (starts-with? message "|decode-map-as failed")
                  , &unit
              :tags $ #{} :js :overview-state-contract
            %{} 'TestEntry (:name |rejects-non-bool-pending)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  assert= true $ match
                    try-js $ do
                      comp-overview
                        assoc
                          assert-type ({}) respo.schema/States
                          , :cursor $ assert-type ([]) (List respo.schema/StateValue)
                        , |2026-09-14 $ {} $ |bad
                          {} (:id |bad) (:text |Bad) (:detail |) (:pending? |true) (:created-time 100)
                      , false
                    (:ok __try_ok) __try_ok
                    (:err message) (starts-with? message "|decode-map-as failed")
                  , &unit
              :tags $ #{} :js :overview-state-contract
            %{} 'TestEntry (:name |preserves-absent-nil-and-false-state-default)
              :code $ quote $ let
                  base $ assoc
                    assert-type ({}) respo.schema/States
                    , :cursor $ assert-type ([]) (List respo.schema/StateValue)
                assert= :comp-overview $ :name $ comp-overview base |2026-09-14 ({})
                assert= :comp-overview $ :name $ comp-overview (assoc base :data None) |2026-09-14 ({})
                assert= :comp-overview $ :name $ comp-overview (assoc base :data false) |2026-09-14 ({})
              :tags $ #{} :js :task-state-contract
            %{} 'TestEntry (:name |preserves-required-cursor-decoder-errors)
              :code $ quote $ let
                  check-prefix! $ fn (state prefix)
                    fn-type $ Fn respo.schema/States String (-> Unit) (:features :io :js-ffi :state)
                    let
                        actual $ match
                          try-js $ do
                            comp-overview state |2026-09-14 $ {}
                            raise |Expected-cursor-error
                          (:ok __try_ok) __try_ok
                          (:err message) message
                      assert= true $ starts-with? actual prefix
                    , &unit
                  base $ assert-type ({}) respo.schema/States
                  check-value! $ fn (value)
                    fn-type $ Fn respo.schema/StateValue (-> Unit) (:features :io :js-ffi :state)
                    check-prefix! (assoc base :cursor value) "|[Respo] expected states cursor as a list, got:"
                    , &unit
                match
                  try-decode-map-as None $ List app.schema/StateKey
                  (:err message) (check-prefix! base message)
                  (:ok _) (raise |Expected-missing-cursor-error)
                check-value! None
                check-value! false
                check-value! 0
                check-value! |
                check-value! $ assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
              :tags $ #{} :js :option-consumer-contract
            %{} 'TestEntry (:name |preserves-keyboard-selection-and-dispatch)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  let
                      element $ fn (node)
                        fn-type $ Fn respo.schema/RenderNode $ -> respo.schema/Element
                        match node
                          (:element value) value
                          (:component _) (raise |Expected-element)
                      child $ fn (parent index)
                        fn-type $ Fn respo.schema/Element Number $ -> respo.schema/RenderNode
                        .unwrap $ :node $ .unwrap
                          nth (:children parent) index
                      mk-event $ fn ()
                        fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                        respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                      mk-nil-bool $ fn ()
                        fn-type $ Fn
                          -> $ JsNullish Bool
                          :features :js-ffi
                        , nil
                      mk-nil-str $ fn ()
                        fn-type $ Fn
                          -> $ JsNullish String
                          :features :js-ffi
                        , nil
                      root $ element $ .unwrap
                        :tree $ comp-overview
                          assoc
                            assert-type ({}) respo.schema/States
                            , :cursor $ assert-type ([]) (List respo.schema/StateValue)
                          , |2026-09-14 $ {}
                      content $ element $ child root 0
                      header $ element $ child content 0
                      global $ match (child header 1)
                        (:component value) value
                        (:element _) (raise |Expected-keydown-component)
                      tree $ element $ .unwrap (:tree global)
                      keydown $ .unwrap $ js-nullish->option
                        .unwrap $ .get (:event tree) :keydown
                      calls $ ref 0
                      dispatch! $ fn (op)
                        fn-type $ Fn schema/Op $ -> Unit
                        swap! calls inc
                        , &unit
                      check-event! $ fn (event expected)
                        fn-type $ Fn respo.schema/RespoEvent Number $ -> Unit
                        reset! calls 0
                        assert= &unit $ keydown event dispatch!
                        assert= expected @calls
                        , &unit
                      reject-dispatch! $ fn (op)
                        fn-type $ Fn schema/Op $ -> Unit
                        raise |Keyboard-dispatch-error
                    check-event! (mk-event) 0
                    check-event!
                      &struct:assoc (mk-event) :key |i
                      , 0
                    check-event!
                      &struct:assoc
                        &struct:assoc (mk-event) :meta? $ mk-nil-bool
                        , :key |i
                      , 0
                    check-event!
                      &struct:assoc
                        &struct:assoc (mk-event) :meta? false
                        , :key |i
                      , 0
                    check-event!
                      &struct:assoc (mk-event) :meta? true
                      , 0
                    check-event!
                      &struct:assoc
                        &struct:assoc (mk-event) :meta? true
                        , :key $ mk-nil-str
                      , 0
                    check-event!
                      &struct:assoc
                        &struct:assoc (mk-event) :meta? true
                        , :key |
                      , 0
                    check-event!
                      &struct:assoc
                        &struct:assoc (mk-event) :meta? true
                        , :key |other
                      , 0
                    check-event!
                      &struct:assoc
                        &struct:assoc (mk-event) :meta? true
                        , :key |i
                      , 1
                    assert= |Keyboard-dispatch-error $ match
                      try-js $ keydown
                        &struct:assoc
                          &struct:assoc (mk-event) :meta? true
                          , :key |i
                        , reject-dispatch!
                      (:ok _) |
                      (:err message) message
                  , &unit
              :tags $ #{} :js :option-condition-contract
        'comp-task $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-task (states task mode) (schema/assert-map! states)
            let
                decoded-task $ match (schema/decode-task-record task)
                  (:ok record) record
                  (:err message) (raise message)
                cursor $ match (get states :cursor)
                  (:some value)
                    decode-map-as value $ List app.schema/StateKey
                  (:none)
                    decode-map-as None $ List app.schema/StateKey
                default-state $ assoc
                  assert-type ({}) (Map schema/DataValue schema/DataValue)
                  , :menu? false
                state $ match (get states :data)
                  (:some value)
                    match value
                      (Bool b)
                        if b
                          decode-map-as value $ Map schema/DataValue schema/DataValue
                          , default-state
                      (Option o)
                        match o
                          (:none) default-state
                          (:some _)
                            decode-map-as value $ Map schema/DataValue schema/DataValue
                      _ $ decode-map-as value $ Map schema/DataValue schema/DataValue
                  (:none) default-state
                menu? $ match (get state :menu?)
                  (:some v)
                    match v
                      (Bool b) b
                      _ false
                  (:none) false
                update-plugin $ use-prompt-with (>> states :drafter)
                  {} (:text "|Task content:")
                    :initial $ :text decoded-task
                    :placeholder |task...
                    :button-text |Edit
                  fn (c s) (schema/Op :states c s)
                delete-plugin $ use-confirm-with (>> states :delete)
                  {} $ :text "|Sure to remove task:"
                  fn (c s) (schema/Op :states c s)
                task-id $ :id decoded-task
              div
                {} (:class-name css-task-base)
                  :style $ style/merge-styles
                    if menu?
                      {} $ :background-color $ hsl 0 0 94
                      {}
                    {}
                  :on-click $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op (-> Unit) (:features :io :state)
                      -> Unit
                      :features :io :state
                    d! $ app.schema/Op :states cursor $ assoc state :menu? true
                    , &unit
                  :on $ {} $ :dragend
                    fn (e d!)
                      fn-type $ Fn respo.schema/RespoEvent
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      d! $ app.schema/Op :task/touch-working task-id
                      , &unit
                  :draggable true
                div
                  {} $ :style ui/flex
                  <> (:text decoded-task) ({})
                comp-modal-menu
                  {} (:title |Operations)
                    :style $ {} $ :width 320
                    :items $ [] (respo-alerts.schema/MenuItem :item :done |Done)
                      respo-alerts.schema/MenuItem :item :pend $ if (= mode :pending) "|Do it now" "|Do it later"
                      respo-alerts.schema/MenuItem :item :touch |Up
                      respo-alerts.schema/MenuItem :item :copy |Copy
                      respo-alerts.schema/MenuItem :item :edit |Edit
                      respo-alerts.schema/MenuItem :item :remove |Remove
                  , menu?
                    fn (d!)
                      fn-type $ Fn
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      d! $ app.schema/Op :states cursor $ assoc state :menu? false
                      , &unit
                    fn (item d!)
                      fn-type $ Fn (JsNullish respo-alerts.schema/MenuItem)
                        Fn schema/Op (-> Unit) (:features :io :state)
                        -> Unit
                        :features :io :state
                      match (js-nullish->option item)
                        (:none)
                          d! $ app.schema/Op :states cursor $ assoc state :menu? false
                        (:some menu-item)
                          let
                              new-state $ assoc state :menu? false
                              action $ match menu-item $
                                :item k _label
                                , k
                              result $ task-menu-action action
                            match result
                              (:done)
                                do
                                  d! $ app.schema/Op :task/finish-working task-id
                                  d! $ app.schema/Op :states cursor new-state
                              (:edit)
                                do
                                  d! $ app.schema/Op :states cursor new-state
                                  .show update-plugin d! $ fn (text)
                                    fn-type $ Fn String (-> Unit) (:features :io :state)
                                    d! $ app.schema/Op :task/update-working $ schema/TaskEdit :id task-id :text (decode-map-as text 'String)
                                    , &unit
                              (:copy)
                                do
                                  copy-task-text! $ :text decoded-task
                                  d! $ app.schema/Op :states cursor new-state
                              (:remove)
                                do
                                  d! $ app.schema/Op :states cursor new-state
                                  .show delete-plugin d! $ fn ()
                                    fn-type $ Fn (-> Unit) (:features :io :state)
                                    d! $ app.schema/Op :task/remove-working task-id
                                    , &unit
                                  , &unit
                              (:pend)
                                do
                                  d! $ app.schema/Op :task/pend task-id
                                  d! $ app.schema/Op :states cursor new-state
                              (:touch)
                                do
                                  d! $ app.schema/Op :task/touch-working task-id
                                  d! $ app.schema/Op :states cursor new-state
                              (:unknown)
                                d! $ app.schema/Op :states cursor new-state
                            , &unit
                      , &unit
                .render update-plugin
                .render delete-plugin
          :schema $ quote $ Fn respo.schema/States (Map Tag TaskValue) Tag (-> respo.schema/Component) (:generics TaskValue) (:features :io :js-ffi :state)
          :tests $ []
            %{} 'TestEntry (:name |accepts-tag-string-number-state-branches)
              :code $ quote $ let
                  task $ {} (:id |task-1) (:text |example) (:detail |) (:pending? false)
                  root $ assoc
                    assoc
                      assoc
                        assoc
                          assert-type ({}) respo.schema/States
                          , :cursor $ [] :root
                        , :panel $ {} $ :data
                          {} $ :menu? false
                      , |task-1 $ {} $ :data
                        {} $ :menu? false
                    , 7 $ {}
                      :data $ {} $ :menu? false
                  tag-branch $ >> root :panel
                  string-branch $ >> root |task-1
                  number-branch $ >> root 7
                assert= :comp-task $ :name $ comp-task tag-branch task :working
                assert= :comp-task $ :name $ comp-task string-branch task :working
                assert= :comp-task $ :name $ comp-task number-branch task :working
                assert= ([] :root :panel)
                  .unwrap $ &map:get tag-branch :cursor
                assert= ([] :root |task-1)
                  .unwrap $ &map:get string-branch :cursor
                assert= ([] :root 7)
                  .unwrap $ &map:get number-branch :cursor
                assert= ([] :root)
                  .unwrap $ calcit.core/get root :cursor
              :tags $ #{} :js
            %{} 'TestEntry (:name |click-preserves-state-and-mixed-cursor)
              :code $ quote $ let
                  cursor $ append
                    append
                      append
                        assert-type ([]) (List respo.schema/StateValue)
                        , :panel
                      , |task-1
                    , 7
                  state $ assoc
                    assoc
                      assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                      , :menu? false
                    , |extra |preserved
                  task $ {} (:id |task-1) (:text |Task) (:detail |) (:pending? false)
                  component $ comp-task
                    assoc
                      assoc
                        assert-type ({}) respo.schema/States
                        , :cursor cursor
                      , :data state
                    , task :working
                  tree $ match
                    .unwrap $ :tree component
                    (:element value) value
                    (:component _) (raise |Expected-task-element)
                  click $ .unwrap $ js-nullish->option
                    .unwrap $ .get (:event tree) :click
                  calls $ ref 0
                  dispatch! $ fn (op)
                    fn-type $ Fn schema/Op $ -> Unit
                    match op
                      (:states path payload)
                        do (assert= cursor path)
                          assert= (assoc state :menu? true) payload
                      _ $ raise |Expected-state-operation
                    swap! calls inc
                    , &unit
                click
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  , dispatch!
                assert= 1 @calls
                assert= false $ .unwrap $ calcit.core/get state :menu?
              :tags $ #{} :js :task-state-contract
            %{} 'TestEntry (:name |rejects-invalid-state-containers)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state)
                  let
                      task $ {} (:id |task-1) (:text |Task) (:detail |) (:pending? false)
                    assert= true $ match
                      try-js $ do
                        comp-task
                          assoc
                            assoc
                              assert-type ({}) respo.schema/States
                              , :cursor $ assert-type ([]) (List respo.schema/StateValue)
                            , :data 7
                          , task :working
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        comp-task
                          assoc
                            assoc
                              assert-type ({}) respo.schema/States
                              , :cursor |invalid
                            , :data $ {} $ :menu? false
                          , task :working
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                  , &unit
              :tags $ #{} :js :task-state-contract
            %{} 'TestEntry (:name |clear-closes-without-changing-task)
              :code $ quote $ let
                  cursor $ append
                    append
                      append
                        assert-type ([]) (List respo.schema/StateValue)
                        , :panel
                      , |task-1
                    , 7
                  state $ assoc
                    assoc
                      assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                      , :menu? true
                    , |extra |preserved
                  states $ assoc
                    assoc
                      assert-type ({}) respo.schema/States
                      , :cursor cursor
                    , :data state
                  element $ fn (node)
                    fn-type $ Fn respo.schema/RenderNode $ -> respo.schema/Element
                    match node
                      (:element value) value
                      (:component _) (raise |Expected-element)
                  child $ fn (parent index)
                    fn-type $ Fn respo.schema/Element Number $ -> respo.schema/RenderNode
                    .unwrap $ :node $ .unwrap
                      nth (:children parent) index
                  root $ element $ .unwrap
                    :tree $ comp-task states
                      {} (:id |task-1) (:text |Task) (:detail |) (:pending? false)
                      , :working
                  menu $ match (child root 1)
                    (:component value) value
                    (:element _) (raise |Expected-menu-component)
                  menu-root $ element $ .unwrap (:tree menu)
                  backdrop $ element $ child menu-root 0
                  card $ element $ child backdrop 0
                  header $ element $ child card 0
                  button $ element $ child header 2
                  click $ .unwrap $ js-nullish->option
                    .unwrap $ .get (:event button) :click
                  calls $ ref 0
                  dispatch! $ fn (operation)
                    fn-type $ Fn schema/Op $ -> Unit
                    match operation
                      (:states path payload)
                        do (assert= cursor path)
                          assert= (assoc state :menu? false) payload
                      _ $ raise |Unexpected-menu-operation
                    swap! calls inc
                    , &unit
                click
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  , dispatch!
                assert= 1 @calls
                assert= true $ .unwrap $ calcit.core/get state :menu?
              :tags $ #{} :js :menu-contract
            %{} 'TestEntry (:name |selection-dispatches-action-and-closes)
              :code $ quote $ let
                  cursor $ append
                    append
                      append
                        assert-type ([]) (List respo.schema/StateValue)
                        , :panel
                      , |task-1
                    , 7
                  state $ assoc
                    assoc
                      assert-type ({}) (Map respo.schema/StateValue respo.schema/StateValue)
                      , :menu? true
                    , |extra |preserved
                  states $ assoc
                    assoc
                      assert-type ({}) respo.schema/States
                      , :cursor cursor
                    , :data state
                  element $ fn (node)
                    fn-type $ Fn respo.schema/RenderNode $ -> respo.schema/Element
                    match node
                      (:element value) value
                      (:component _) (raise |Expected-element)
                  child $ fn (parent index)
                    fn-type $ Fn respo.schema/Element Number $ -> respo.schema/RenderNode
                    .unwrap $ :node $ .unwrap
                      nth (:children parent) index
                  root $ element $ .unwrap
                    :tree $ comp-task states
                      {} (:id |task-1) (:text |Task) (:detail |) (:pending? false)
                      , :working
                  menu $ match (child root 1)
                    (:component value) value
                    (:element _) (raise |Expected-menu-component)
                  menu-root $ element $ .unwrap (:tree menu)
                  backdrop $ element $ child menu-root 0
                  card $ element $ child backdrop 0
                  header $ element $ child card 0
                  button $ element $ child
                    element $ child card 1
                    , 0
                  click $ .unwrap $ js-nullish->option
                    .unwrap $ .get (:event button) :click
                  calls $ ref 0
                  dispatch! $ fn (operation)
                    fn-type $ Fn schema/Op $ -> Unit
                    match operation
                      (:states path payload)
                        do (assert= cursor path)
                          assert= (assoc state :menu? false) payload
                      (:task/finish-working id) (assert= |task-1 id)
                      _ $ raise |Unexpected-menu-operation
                    swap! calls inc
                    , &unit
                click
                    fn ()
                      fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                      respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                  , dispatch!
                assert= 2 @calls
                assert= true $ .unwrap $ calcit.core/get state :menu?
              :tags $ #{} :js :menu-contract
            %{} 'TestEntry (:name |preserves-absent-nil-and-false-state-default)
              :code $ quote $ let
                  task $ {} (:id |task-1) (:text |Task) (:detail |) (:pending? false)
                  base $ assoc
                    assert-type ({}) respo.schema/States
                    , :cursor $ assert-type ([]) (List respo.schema/StateValue)
                assert= :comp-task $ :name $ comp-task base task :working
                assert= :comp-task $ :name $ comp-task (assoc base :data None) task :working
                assert= :comp-task $ :name $ comp-task (assoc base :data false) task :working
              :tags $ #{} :js :task-state-contract
        'comp-title $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-title (title child on-click)
            div
              {} (:class-name css-title)
                :style $ if (.some? on-click)
                  {} $ :cursor :pointer
                  {}
                :on-click $ fn (e d!)
                  fn-type $ Fn respo.schema/RespoEvent
                    Fn schema/Op $ -> Unit
                    -> Unit
                  match on-click
                    (:some handler) (handler e d!)
                    (:none) &unit
                  , &unit
              <> title
              respo.comp.space/space-x 16
              , child
          :schema $ quote $ Fn String (Option respo.schema/Component)
            Option $ Fn respo.schema/RespoEvent
              Fn schema/Op $ -> Unit
              -> Unit
            -> respo.schema/Component
          :tests $ []
            %{} 'TestEntry (:name |absent-handler)
              :code $ quote $ let
                  component $ comp-title |Title
                  tree $ match
                    .unwrap $ :tree component
                    (:element element) element
                    (:component _) (raise |Expected-title-element)
                assert-type tree respo.schema/Element
                assert= 0 $ .len $ :style tree
                assert= 2 $ .len $ :children tree
              :tags $ #{} :js :title-contract
            %{} 'TestEntry (:name |explicit-none)
              :code $ quote $ let
                  component $ comp-title |Title None None
                  tree $ match
                    .unwrap $ :tree component
                    (:element element) element
                    (:component _) (raise |Expected-title-element)
                assert-type tree respo.schema/Element
                assert= 0 $ .len $ :style tree
                assert= 2 $ .len $ :children tree
              :tags $ #{} :js :title-contract
            %{} 'TestEntry (:name |callback-once)
              :code $ quote $ let
                  evaluations $ ref 0
                  calls $ ref 0
                  handler $ fn (e d!)
                    fn-type $ Fn respo.schema/RespoEvent
                      Fn schema/Op $ -> Unit
                      -> Unit
                    reset! calls $ inc @calls
                    , &unit
                  dispatch! $ fn (op)
                    fn-type $ Fn schema/Op $ -> Unit
                    , &unit
                let
                    component $ comp-title |Title None $ do
                      reset! evaluations $ inc @evaluations
                      Some handler
                    tree $ match
                      .unwrap $ :tree component
                      (:element element) element
                      (:component _) (raise |Expected-title-element)
                  assert-type tree respo.schema/Element
                  assert= 1 @evaluations
                  assert= 0 @calls
                  let
                      click $ .unwrap $ js-nullish->option
                        .unwrap $ .get (:event tree) :click
                    click
                        fn ()
                          fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                          respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                      , dispatch!
                    assert= 1 @calls
                    click
                        fn ()
                          fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                          respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                      , dispatch!
                    assert= 2 @calls
                    assert= 1 @evaluations
              :tags $ #{} :js :title-contract
            %{} 'TestEntry (:name |child-once)
              :code $ quote $ let
                  evaluations $ ref 0
                  component $ comp-title |Parent $ Some
                    do
                      reset! evaluations $ inc @evaluations
                      comp-title |Child
                  tree $ match
                    .unwrap $ :tree component
                    (:element element) element
                    (:component _) (raise |Expected-title-element)
                assert-type tree respo.schema/Element
                assert= 1 @evaluations
                assert= 3 $ .len $ :children tree
              :tags $ #{} :js :title-contract
            %{} 'TestEntry (:name |legacy-empty-handler-values)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io :js-ffi :state) (:open :reflect)
                  let
                      evaluations $ ref 0
                      mk-nil $ fn ()
                        fn-type $ Fn
                          -> $ JsNullish Unit
                          :features :js-ffi
                        , nil
                      old-nil $ do
                        reset! evaluations $ inc @evaluations
                        mk-nil
                      old-false $ do
                        reset! evaluations $ inc @evaluations
                        , false
                      dispatch! $ fn (op)
                        fn-type $ Fn schema/Op $ -> Unit
                        raise |Unexpected-dispatch
                    assert= true $ js-nullish? old-nil
                    assert= false old-false
                    assert= false $ fn? old-nil
                    assert= false $ fn? old-false
                    let
                        component $ comp-title |Title None None
                        tree $ match
                          .unwrap $ :tree component
                          (:element element) element
                          (:component _) (raise |Expected-title-element)
                      assert-type tree respo.schema/Element
                      let
                          click $ .unwrap $ js-nullish->option
                            .unwrap $ .get (:event tree) :click
                        click
                            fn ()
                              fn-type $ Fn (-> respo.schema/RespoEvent) (:features :js-ffi)
                              respo.util.format/event->edn $ js-cast (calcit.js/new js/Event |click) 'respo.dom/DomEvent
                          , dispatch!
                      assert= 0 $ .len $ :style tree
                      assert= 2 @evaluations
                  , &unit
              :tags $ #{} :js :title-contract
        'copy-task-text! $ %{} 'CodeEntry
          :code $ quote $ defn copy-task-text! (text)
            let
                copy-fn! $ js-cast copy! $ Fn String (-> Unit) (:features :js-ffi)
              copy-fn! text
          :schema $ quote $ Fn String (-> Unit) (:features :js-ffi)
        'css-task-base $ %{} 'CodeEntry
          :code $ quote $ defstyle css-task-base
            {}
              |$0 $ {}
                :border-bottom $ str "|1px solid " $ hsl 0 0 90
                :line-height |24px
                :padding "|8px 8px"
                :overflow :auto
                :user-select :none
                :transition-duration |200ms
              |$0:hover $ {} $ :background-color
                hsl 0 0 80 $ Some 0.1
          :schema $ quote String
        'css-title $ %{} 'CodeEntry
          :code $ quote $ defstyle css-title
            {} $ |$0 $ style/merge-styles ui/row-middle
              {} (:margin "|8px 0") (:font-family ui/font-fancy)
                :color $ hsl 0 0 50
                :font-size 16
                :font-weight 300
          :schema $ quote String
        'task-menu-action $ %{} 'CodeEntry
          :code $ quote $ defn task-menu-action (action)
            match (decode-map-as action 'Tag)
              :done $ TaskMenuAction :done
              :edit $ TaskMenuAction :edit
              :copy $ TaskMenuAction :copy
              :remove $ TaskMenuAction :remove
              :pend $ TaskMenuAction :pend
              :touch $ TaskMenuAction :touch
              _ $ TaskMenuAction :unknown
          :schema $ quote $ Fn Input (-> TaskMenuAction) (:generics Input)
          :tests $ []
            %{} 'TestEntry (:name |decodes-task-menu-actions)
              :code $ quote $ do
                assert= (TaskMenuAction :remove) (task-menu-action :remove)
                assert= (TaskMenuAction :done) (task-menu-action :done)
                assert= (TaskMenuAction :unknown) (task-menu-action :other)
              :tags $ #{} :client
            %{} 'TestEntry (:expect-trap "|decode-map-as failed") (:name |rejects-non-tag-action)
              :code $ quote $ do (task-menu-action 1) &unit
              :tags $ #{} :client
        'task-sort-key $ %{} 'CodeEntry
          :code $ quote $ defn task-sort-key (task)
            negate $ match (calcit.core/get task :touched-time)
              (:some value)
                if
                  or (&= value None) (&= value false)
                  match (calcit.core/get task :created-time)
                    (:some v) (decode-map-as v Number)
                    (:none) (decode-map-as None Number)
                  decode-map-as value Number
              (:none)
                match (calcit.core/get task :created-time)
                  (:some v) (decode-map-as v Number)
                  (:none) (decode-map-as None Number)
          :schema $ quote $ Fn (Map Tag V) (-> Number) (:generics V)
          :tests $ []
            %{} 'TestEntry (:name |preserves-effective-timestamp)
              :code $ quote $ do
                assert= -200 $ task-sort-key $ {} (:touched-time 200) (:created-time 100)
                assert= 0 $ task-sort-key $ {} (:touched-time 0) (:created-time 100)
                assert= 5 $ task-sort-key $ {} (:touched-time -5) (:created-time 100)
                assert= -100 $ task-sort-key $ {} (:touched-time None) (:created-time 100)
                assert= -100 $ task-sort-key $ {} (:touched-time false) (:created-time 100)
                assert= -100 $ task-sort-key $ {} (:created-time 100)
                assert= -200 $ task-sort-key $ {} (:touched-time 200) (:created-time |unused)
              :tags $ #{} :client :task-sort-contract
            %{} 'TestEntry (:name |rejects-invalid-effective-timestamp)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :js-ffi)
                  let
                      empty-task $ assert-type ({}) (Map Tag schema/DataValue)
                    assert= true $ match
                      try-js $ do
                        task-sort-key $ -> empty-task (assoc :touched-time |invalid) (assoc :created-time 100)
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do
                        task-sort-key $ {} $ :created-time |invalid
                        , false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                    assert= true $ match
                      try-js $ do (task-sort-key empty-task) false
                      (:ok __try_ok) __try_ok
                      (:err message) (starts-with? message "|decode-map-as failed")
                  , &unit
              :tags $ #{} :js :task-sort-contract
            %{} 'TestEntry (:name |preserves-descending-task-order)
              :code $ quote $ let
                  empty-task $ assert-type ({}) (Map Tag schema/DataValue)
                  older $ -> empty-task (assoc :id |older) (assoc :created-time 100)
                  newer $ -> empty-task (assoc :id |newer) (assoc :created-time 200)
                  touched $ -> empty-task (assoc :id |touched) (assoc :created-time 10) (assoc :touched-time 300)
                assert= ([] touched newer older)
                  &list:sort-by ([] older touched newer)
                    fn (task)
                      fn-type $ Fn (Map Tag schema/DataValue) (-> Number)
                      task-sort-key task
              :tags $ #{} :client :task-sort-contract
            %{} 'TestEntry
              :name |preserves-full-errors-and-unselected-created-time
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :js-ffi)
                  let
                      empty-task $ assert-type ({}) (Map Tag schema/DataValue)
                    match (try-decode-map-as None 'Number)
                      (:err message)
                        assert= message $ match
                          try-js $ task-sort-key empty-task
                          (:ok _) |
                          (:err failure) failure
                      (:ok _) (raise |Expected-invalid-time)
                    match (try-decode-map-as false 'Number)
                      (:err message)
                        assert= message $ match
                          try-js $ task-sort-key $ {} (:touched-time false) (:created-time false)
                          (:ok _) |
                          (:err failure) failure
                      (:ok _) (raise |Expected-invalid-time)
                    match (try-decode-map-as false 'Number)
                      (:err message)
                        assert= message $ match
                          try-js $ task-sort-key $ -> empty-task (assoc :touched-time None) (assoc :created-time false)
                          (:ok _) |
                          (:err failure) failure
                      (:ok _) (raise |Expected-invalid-time)
                    match (try-decode-map-as | 'Number)
                      (:err message)
                        assert= message $ match
                          try-js $ task-sort-key $ -> empty-task (assoc :touched-time |) (assoc :created-time 100)
                          (:ok _) |
                          (:err failure) failure
                      (:ok _) (raise |Expected-invalid-time)
                    match (try-decode-map-as true 'Number)
                      (:err message)
                        assert= message $ match
                          try-js $ task-sort-key $ -> empty-task (assoc :touched-time true) (assoc :created-time 100)
                          (:ok _) |
                          (:err failure) failure
                      (:ok _) (raise |Expected-invalid-time)
                    assert= 0 $ task-sort-key $ -> empty-task (assoc :touched-time 0) (assoc :created-time |unselected)
                    assert= 5 $ task-sort-key $ -> empty-task (assoc :touched-time -5)
                      assoc :created-time $ assert-type ([]) (List schema/DataValue)
                  , &unit
              :tags $ #{} :js :task-sort-contract
            %{} 'TestEntry (:expect-trap "|decode-map-as failed") (:name |rejects-invalid-touched-time-native)
              :code $ quote $ let
                  empty-task $ assert-type ({}) (Map Tag schema/DataValue)
                task-sort-key $ -> empty-task (assoc :touched-time |invalid) (assoc :created-time 100)
                , &unit
              :tags $ #{} :client
            %{} 'TestEntry (:expect-trap "|decode-map-as failed") (:name |rejects-missing-timestamps-native)
              :code $ quote $ do
                task-sort-key $ assert-type ({}) (Map Tag schema/DataValue)
                , &unit
              :tags $ #{} :client
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.overview $ :require
          respo-ui.core :refer $ hsl
          respo-ui.css :as css
          respo.css :refer $ defstyle
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> >> <> span div button textarea input a defeffect
          respo.comp.space :refer $ =<
          app.config :as config
          app.style :as style
          feather.core :refer $ comp-i comp-icon
          |dayjs :default dayjs
          |copy-text-to-clipboard :default copy!
          respo-alerts.core :refer $ comp-prompt comp-modal comp-modal-menu use-prompt-with use-confirm-with
    'app.comp.profile $ %{} 'FileEntry
      :defs $ {}
        'comp-profile $ %{} 'CodeEntry
          :code $ quote $ defcomp comp-profile (user members)
            div
              {} (:class-name css/flex)
                :style $ {} $ :padding 16
              div
                {} $ :style $ {} (:max-width 800) (:margin :auto)
                div
                  {} (:class-name css/font-fancy)
                    :style $ {} (:font-size 32) (:font-weight 100)
                  <> $ match (get user :name)
                    (:some raw)
                      match (try-decode-map-as raw String)
                        (:ok value) (str "|Hello! " value)
                        (:err _) "|Hello! "
                    (:none) "|Hello! "
                respo.comp.space/space-y 16
                div
                  {} $ :class-name css/row
                  <> |Members:
                  respo.comp.space/space-x 8
                  list->
                    {} $ :class-name css/row
                    .to-list $ member-labels members css-member-label
                respo.comp.space/space-y 48
                div ({})
                  button
                    {} (:class-name css/button)
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        js-ffi.browser/location-replace! $ str
                          :origin $ js-ffi.browser/location-snapshot
                          , |?time= $ js-ffi.shared/now-ms
                        , &unit
                    <> |Refresh
                  respo.comp.space/space-x 16
                  button
                    {} (:class-name css/button)
                      :style $ {} (:color :red) (:border-color :red)
                      :on-click $ fn (e d!)
                        fn-type $ Fn respo.schema/RespoEvent
                          Fn schema/Op (-> Unit) (:features :io :state)
                          -> Unit
                          :features :io :js-ffi :state
                        d! $ app.schema/Op :user/log-out
                        js-ffi.browser/storage-remove! $ :storage-key config/site
                        , &unit
                    <> "|Log out"
          :schema $ quote $ Fn (Map Tag UserVal) (Map MemberKey String) (-> respo.schema/Component) (:generics UserVal MemberKey)
          :tests $ [] $ %{} 'TestEntry (:name |preserves-greeting-stringification)
            :code $ quote $
              fn ()
                fn-type $ Fn (-> Unit) (:features :js-ffi)
                let
                    element $ fn (node)
                      fn-type $ Fn respo.schema/RenderNode $ -> respo.schema/Element
                      match node
                        (:element value) value
                        (:component _) (raise |Expected-profile-element)
                    child $ fn (parent index)
                      fn-type $ Fn respo.schema/Element Number $ -> respo.schema/RenderNode
                      .unwrap $ :node $ .unwrap
                        nth (:children parent) index
                    mk-nil $ fn ()
                      fn-type $ Fn (-> Dynamic) (:features :js-ffi)
                      , nil
                    members $ decode-map-as ({}) (Map Number String)
                    check-user! $ fn (user expected)
                      fn-type $ Fn (Map Tag Dynamic) String (-> Unit) (:features :js-ffi)
                      let
                          root $ element $ .unwrap
                            :tree $ comp-profile user members
                          content $ element $ child root 0
                          heading $ element $ child content 0
                          text $ element $ child heading 0
                        assert=
                          [] $ [] :inner-text expected
                          :attrs text
                      , &unit
                  check-user! ({}) "|Hello! "
                  check-user!
                    {} $ :name $ mk-nil
                    , "|Hello! "
                  check-user!
                    {} $ :name false
                    str "|Hello! " false
                  check-user!
                    {} $ :name 0
                    str "|Hello! " 0
                  check-user!
                    {} $ :name |
                    str "|Hello! " |
                  check-user!
                    {} $ :name |Ada
                    str "|Hello! " |Ada
                , &unit
            :tags $ #{} :js :option-leaf-contract
        'css-member-label $ %{} 'CodeEntry
          :code $ quote $ defstyle css-member-label
            {} $ |$0 $ {} (:padding "|0 8px")
              :border $ str "|1px solid " $ hsl 0 0 80
              :border-radius |16px
              :margin "|0 4px"
          :schema $ quote String
        'member-labels $ %{} 'CodeEntry
          :code $ quote $ defn member-labels (members class-name)
            .filter-map-kv members $ fn (key username)
              MapEntryDecision :keep key $ div
                {} $ :class-name class-name
                <> username
          :schema $ quote $ Fn (Map MemberKey String) String
            -> $ Map MemberKey respo.schema/Element
            :generics MemberKey
          :tests $ []
            %{} 'TestEntry (:name |preserves-number-key-and-guest)
              :code $ quote $ assert=
                {} $ 7 $ div
                  {} $ :class-name |member-label
                  <> "|访客"
                member-labels
                  {} $ 7 "|访客"
                  , |member-label
              :tags $ #{} :client
            %{} 'TestEntry (:name |preserves-string-key-and-empty-name)
              :code $ quote $ assert=
                {} $ |session $ div
                  {} $ :class-name |member-label
                  <> |
                member-labels
                  {} $ |session |
                  , |member-label
              :tags $ #{} :client
            %{} 'TestEntry (:name |preserves-tag-key-and-member-name)
              :code $ quote $ assert=
                {} $ :session $ div
                  {} $ :class-name |member-label
                  <> |Ada
                member-labels
                  {} $ :session |Ada
                  , |member-label
              :tags $ #{} :client
            %{} 'TestEntry (:name |empty-members)
              :code $ quote $ assert= ({})
                member-labels ({}) |member-label
              :tags $ #{} :client
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.comp.profile $ :require
          respo-ui.core :refer $ hsl
          respo-ui.css :as css
          app.schema :as schema
          respo-ui.core :as ui
          respo.core :refer $ defcomp list-> <> span div button
          respo.css :refer $ defstyle
          respo.comp.space :refer $ =<
          app.config :as config
    'app.config $ %{} 'FileEntry
      :defs $ {}
        'SiteConfig $ %{} 'CodeEntry
          :code $ quote $ defstruct SiteConfig (:port Number) (:title String) (:icon String) (:dev-ui String) (:release-ui String) (:cdn-url String) (:theme String) (:storage-key String) (:storage-file String)
          :schema $ quote StructDef
        'dev? $ %{} 'CodeEntry
          :code $ quote $ def dev?
            = |dev $
              get-env |mode
              , .unwrap-or |release
          :schema $ quote Bool
        'site $ %{} 'CodeEntry
          :code $ quote $ def site
            SiteConfig :port 11009 :title |Timegrass :icon |http://cdn.tiye.me/logo/timegrass.png :dev-ui |http://localhost:8100/main.css :release-ui |http://cdn.tiye.me/favored-fonts/main.css :cdn-url |http://cdn.tiye.me/timegrass/ :theme |#51C766 :storage-key |timegrass :storage-file |storage.cirru
          :schema $ quote SiteConfig
          :tests $ [] $ %{} 'TestEntry (:name |keeps-storage-and-port-contract)
            :code $ quote $ do
              assert= 11009 $ :port site
              assert= |timegrass $ :storage-key site
              assert= |storage.cirru $ :storage-file site
            :tags $ #{} :client :server
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.config
    'app.schema $ %{} 'FileEntry
      :defs $ {}
        'ClientMessage $ %{} 'CodeEntry
          :doc "|Typed browser-to-server synchronization and business envelope."
          :code $ quote $ defenum ClientMessage (:sync/active Number) (:sync/heartbeat Number) (:sync/idle Number) (:sync/resume Number) (:sync/ack Number) (:dispatch app.schema/Op)
          :schema $ quote EnumDef
        'ClientStoreView $ %{} 'CodeEntry
          :code $ quote $ defstruct ClientStoreView
            :fields $ Map Tag app.schema/DataValue
            :impls edn-diff/ToTwigVal
          :schema $ quote StructDef
        'ClientStoreView-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl ClientStoreView edn-diff/ToTwigVal (.to-twig-val client-store-view->twig-val)
          :schema $ quote Impl
        'DataValue $ %{} 'CodeEntry
          :code $ quote $ defunion DataValue Bool Number String Tag (Option app.schema/DataValue) (List app.schema/DataValue) (Map app.schema/DataValue app.schema/DataValue)
          :schema $ quote UnionDef
        'DatabaseRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct DatabaseRecord (:today String)
            :users $ Map String app.schema/UserRecord
            :sessions $ Map Number app.schema/SessionRecord
          :schema $ quote StructDef
        'FinishedTaskView $ %{} 'CodeEntry
          :code $ quote $ defstruct FinishedTaskView (:id String) (:text String) (:finished-time Number)
          :schema $ quote StructDef
        'HistoryRoute $ %{} 'CodeEntry
          :code $ quote $ defstruct HistoryRoute (:year Number) (:week Number) (:start String) (:end String) (:impls edn-diff/ToTwigVal)
          :schema $ quote StructDef
        'HistoryRoute-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl HistoryRoute edn-diff/ToTwigVal (.to-twig-val history-route->twig-val)
          :schema $ quote Impl
        'HistoryRouteView $ %{} 'CodeEntry
          :doc "|历史页面的必需年份/周序视图；只校验 UI 使用的 year/week，不把服务端的 start/end 要求带入页面。"
          :code $ quote $ defstruct HistoryRouteView (:year Number) (:week Number)
          :schema $ quote StructDef
        'LegacyDatabaseView $ %{} 'CodeEntry
          :doc "|旧 Map 数据通过 decode-database 后的必需字段视图；复用既有 users 解码边界，不改变存储格式或额外元数据。"
          :code $ quote $ defstruct LegacyDatabaseView (:today String)
            :users $ Map String app.schema/DataValue
          :schema $ quote StructDef
        'LoginState $ %{} 'CodeEntry (:doc "|登录组件的必需字段视图；原始 state Map 继续保留额外字段并用于更新。")
          :code $ quote $ defstruct LoginState (:username String) (:password String)
          :schema $ quote StructDef
        'MessageDecodeError $ %{} 'CodeEntry
          :code $ quote $ defenum MessageDecodeError (:invalid String)
          :schema $ quote EnumDef
        'NoteEdit $ %{} 'CodeEntry
          :code $ quote $ defstruct NoteEdit (:id String) (:text String)
          :schema $ quote StructDef
        'NoteRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct NoteRecord (:id String) (:text String) (:time Number)
            :updated-time $ Option Number
            :impls edn-diff/ToTwigVal
          :schema $ quote StructDef
        'NoteRecord-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl NoteRecord edn-diff/ToTwigVal (.to-twig-val note-record->twig-val)
          :schema $ quote Impl
        'NotesRoute $ %{} 'CodeEntry
          :code $ quote $ defstruct NotesRoute (:year Number) (:month Number) (:impls edn-diff/ToTwigVal)
          :schema $ quote StructDef
        'NotesRoute-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl NotesRoute edn-diff/ToTwigVal (.to-twig-val notes-route->twig-val)
          :schema $ quote Impl
        'NotificationRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct NotificationRecord (:id String) (:text String) (:impls edn-diff/ToTwigVal)
          :schema $ quote StructDef
        'NotificationRecord-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl NotificationRecord edn-diff/ToTwigVal (.to-twig-val notification-record->twig-val)
          :schema $ quote Impl
        'Op $ %{} 'CodeEntry
          :code $ quote $ defenum Op (:today String) (:session/connect) (:session/disconnect) (:session/remove-message String)
            :user/log-in $ List String
            :user/sign-up $ List String
            :user/log-out
            :router/change app.schema/Route
            :task/create-working String
            :task/remove-working String
            :task/finish-working String
            :task/update-working app.schema/TaskEdit
            :task/touch-working String
            :task/put-back String
            :task/pend String
            :note/add String
            :note/edit app.schema/NoteEdit
            :note/remove String
            :effect/persist
            :effect/ping
            :effect/pong
            :effect/connect
            :states (List app.schema/StateKey) app.schema/DataValue
          :schema $ quote EnumDef
        'RawEnvelope $ %{} 'CodeEntry
          :code $ quote $ def RawEnvelope
            defenum RawEnvelope (:generics A B C) (:effect/pong) (:today A) (:note/add A) (:note/edit A) (:note/remove A) (:router/change A) (:session/remove-message A) (:sync/ack A) (:sync/active A) (:task/create-working A) (:task/finish-working A) (:task/pend A) (:task/put-back A) (:task/remove-working A) (:task/touch-working A) (:task/update-working A) (:user/log-in A) (:user/sign-up A) (:replace A) (:snapshot A B) (:states A B) (:patch A B C)
          :schema $ quote EnumDef
        'Route $ %{} 'CodeEntry
          :code $ quote $ defenum Route (:home) (:profile) (:history app.schema/HistoryRoute) (:notes app.schema/NotesRoute) (:impls edn-diff/ToTwigVal)
          :schema $ quote EnumDef
        'Route-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl Route edn-diff/ToTwigVal (.to-twig-val route->twig-val)
          :schema $ quote Impl
        'ServerMessage $ %{} 'CodeEntry
          :doc "|Typed server snapshot, patch, and heartbeat envelope."
          :code $ quote $ defenum ServerMessage
            :snapshot Number $ Map Tag app.schema/DataValue
            :patch Number Number $ List recollect.edn-diff/TwigChange
            :effect/pong
          :schema $ quote EnumDef
        'SessionRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct SessionRecord (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router app.schema/Route
            :messages $ Map String app.schema/NotificationRecord
            :impls edn-diff/ToTwigVal
          :schema $ quote StructDef
        'SessionRecord-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl SessionRecord edn-diff/ToTwigVal (.to-twig-val session-record->twig-val)
          :schema $ quote Impl
        'StateKey $ %{} 'CodeEntry
          :code $ quote $ defunion StateKey Tag String Number
          :schema $ quote UnionDef
        'TaskEdit $ %{} 'CodeEntry
          :code $ quote $ defstruct TaskEdit (:id String) (:text String)
          :schema $ quote StructDef
        'TaskRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct TaskRecord (:id String) (:text String) (:detail String) (:pending? Bool)
            :created-time $ Option Number
            :touched-time $ Option Number
            :finished-time $ Option Number
            :archived-time $ Option Number
            :impls edn-diff/ToTwigVal
          :schema $ quote StructDef
        'TaskRecord-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl TaskRecord edn-diff/ToTwigVal (.to-twig-val task-record->twig-val)
          :schema $ quote Impl
        'UserRecord $ %{} 'CodeEntry
          :code $ quote $ defstruct UserRecord (:id String) (:name String)
            :nickname $ Option String
            :avatar $ Option String
            :password $ Option String
            :tasks app.schema/UserTasks
            :notes $ Map String app.schema/NoteRecord
            :impls edn-diff/ToTwigVal
          :schema $ quote StructDef
        'UserRecord-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl UserRecord edn-diff/ToTwigVal (.to-twig-val user-record->twig-val)
          :schema $ quote Impl
        'UserTasks $ %{} 'CodeEntry
          :code $ quote $ defstruct UserTasks
            :working $ Map String app.schema/TaskRecord
            :pending $ Map String app.schema/TaskRecord
            :finished $ Map String app.schema/TaskRecord
          :schema $ quote StructDef
        'add-session-message $ %{} 'CodeEntry
          :code $ quote $ defn add-session-message (db sid id text)
            update-session db sid $ fn (session-record)
              struct-with session-record $ :messages $ assoc (:messages session-record) id (NotificationRecord :id id :text text)
          :schema $ quote $ Fn DatabaseRecord Number String String (-> DatabaseRecord)
        'append-opt-num-twig $ %{} 'CodeEntry
          :code $ quote $ defn append-opt-num-twig (entries k opt)
            match opt
              (:none) entries
              (:some n)
                append entries $ edn-diff/twig-field k $ edn-diff/num->twig-val n
          :schema $ quote $ Fn (List edn-diff/TwigEntry) Tag (Option Number)
            -> $ List edn-diff/TwigEntry
        'append-opt-str-twig $ %{} 'CodeEntry
          :code $ quote $ defn append-opt-str-twig (entries k opt)
            match opt
              (:none) entries
              (:some s)
                append entries $ edn-diff/twig-field k $ edn-diff/str->twig-val s
          :schema $ quote $ Fn (List edn-diff/TwigEntry) Tag (Option String)
            -> $ List edn-diff/TwigEntry
        'assert-map! $ %{} 'CodeEntry
          :code $ quote $ defn assert-map! (value)
            let
                _checked $ decode-map-as value 'Map
              , &unit
          :schema $ quote $ Fn T (-> Unit) (:generics T) (:open :decode)
        'assoc-legacy-optional $ %{} 'CodeEntry
          :code $ quote $ defn assoc-legacy-optional (data key field)
            match field
              (:some value) (assoc data key value)
              (:none) (assoc data key None)
          :schema $ quote $ Fn (Map Tag Dynamic) Tag (Option T)
            -> $ Map Tag Dynamic
            :generics T
            :open :decode
        'assoc-opt-num $ %{} 'CodeEntry
          :code $ quote $ defn assoc-opt-num (m k opt)
            match opt
              (:some v) (assoc m k v)
              (:none) m
          :schema $ quote $ Fn (Map Tag DataValue) Tag (Option Number)
            -> $ Map Tag DataValue
        'assoc-opt-str $ %{} 'CodeEntry
          :code $ quote $ defn assoc-opt-str (m k opt)
            match opt
              (:some v) (assoc m k v)
              (:none) m
          :schema $ quote $ Fn (Map Tag DataValue) Tag (Option String)
            -> $ Map Tag DataValue
        'client-message-to-wire $ %{} 'CodeEntry
          :code $ quote $ defn client-message-to-wire (message)
            match message
              (:sync/active revision) (wire-pair-list :sync/active revision)
              (:sync/heartbeat revision) (wire-pair-list :sync/heartbeat revision)
              (:sync/idle revision) (wire-pair-list :sync/idle revision)
              (:sync/resume revision) (wire-pair-list :sync/resume revision)
              (:sync/ack revision) (wire-pair-list :sync/ack revision)
              (:dispatch op)
                wire-pair-list :dispatch $ op-to-wire op
          :schema $ quote $ Fn ClientMessage
            -> $ List DataValue
        'client-store-view->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn client-store-view->twig-val (view)
            data-map->twig-val $ :fields view
          :schema $ quote $ Fn ClientStoreView (-> edn-diff/TwigVal)
        'data-map->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn data-map->twig-val (m)
            let
                init $ assert-type ([]) (List edn-diff/TwigEntry)
              edn-diff/TwigVal :map $ foldl (map-entries m) init $ fn (acc pair)
                append acc $ edn-diff/twig-field (:key pair)
                  data-value->twig-val $ :value pair
          :schema $ quote $ Fn (Map Tag DataValue) (-> edn-diff/TwigVal)
        'data-value->twig-key $ %{} 'CodeEntry
          :code $ quote $ defn data-value->twig-key (k)
            match k
              (Tag t)
                Result :ok $ edn-diff/tag->twig-key t
              (String s)
                Result :ok $ edn-diff/str->twig-key s
              (Number n)
                Result :ok $ edn-diff/num->twig-key n
              _ $ Result :err "|Expected Tag, String, or Number key in DataValue map"
          :schema $ quote $ Fn DataValue
            -> $ Result edn-diff/TwigKey String
        'data-value->twig-key-total $ %{} 'CodeEntry
          :code $ quote $ defn data-value->twig-key-total (k)
            match k
              (Tag t) (edn-diff/tag->twig-key t)
              (String s) (edn-diff/str->twig-key s)
              (Number n) (edn-diff/num->twig-key n)
              (Bool b)
                edn-diff/str->twig-key $ if b |true |false
              (Option opt)
                match opt
                  (:none) (edn-diff/str->twig-key |nil)
                  (:some inner) (data-value->twig-key-total inner)
              (List _)
                edn-diff/str->twig-key $ format-cirru-edn k
              (Map _)
                edn-diff/str->twig-key $ format-cirru-edn k
          :schema $ quote $ Fn DataValue (-> edn-diff/TwigKey)
        'data-value->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn data-value->twig-val (v)
            match v
              (Bool b) (edn-diff/bool->twig-val b)
              (Number n) (edn-diff/num->twig-val n)
              (String s) (edn-diff/str->twig-val s)
              (Tag t) (edn-diff/tag->twig-val t)
              (Option opt)
                match opt
                  (:none) (edn-diff/TwigVal :nil)
                  (:some inner) (data-value->twig-val inner)
              (List xs)
                edn-diff/TwigVal :list $ map xs data-value->twig-val
              (Map m)
                let
                    init $ assert-type ([]) (List edn-diff/TwigEntry)
                  edn-diff/TwigVal :map $ foldl (map-entries m) init $ fn (acc pair)
                    let
                        tk $ edn-diff/unique-twig-key acc $ data-value->twig-key-total (:key pair)
                        tv $ data-value->twig-val $ :value pair
                      append acc $ edn-diff/TwigEntry :key tk :val tv
          :schema $ quote $ Fn DataValue (-> edn-diff/TwigVal)
        'database $ %{} 'CodeEntry
          :code $ quote $ def database
            {}
              :sessions $ do session $ {}
              :users $ do user $ {}
              :today |2018-08-07
          :schema $ quote $ Map Tag DataValue
        'database-to-map $ %{} 'CodeEntry
          :code $ quote $ defn database-to-map (db)
            let
                base $ assert-type ({}) (Map Tag DataValue)
                users $ filter-map-kv (:users db)
                  fn (k v)
                    MapEntryDecision :keep k $ user-to-map v
                sessions $ filter-map-kv (:sessions db)
                  fn (k v)
                    MapEntryDecision :keep k $ session-to-map v
              -> base
                assoc :today $ :today db
                assoc :users users
                assoc :sessions sessions
          :schema $ quote $ Fn DatabaseRecord
            -> $ Map Tag DataValue
        'decode-client-message $ %{} 'CodeEntry
          :code $ quote $ defn decode-client-message (data)
            let
                message $ if (enum? data)
                  &enum:assoc data 0 $ normalize-enum-head $ &enum:nth data 0
                  , data
              match message
                (:sync/active revision)
                  match (try-decode-map-as revision 'Number)
                    (:ok rev)
                      Result :ok $ ClientMessage :sync/active rev
                    (:err _)
                      invalid-message $ str "|Expected numeric active revision, got: " revision
                (:sync/heartbeat revision)
                  match (try-decode-map-as revision 'Number)
                    (:ok rev)
                      Result :ok $ ClientMessage :sync/heartbeat rev
                    (:err _)
                      invalid-message $ str "|Expected numeric heartbeat revision, got: " revision
                (:sync/idle revision)
                  match (try-decode-map-as revision 'Number)
                    (:ok rev)
                      Result :ok $ ClientMessage :sync/idle rev
                    (:err _)
                      invalid-message $ str "|Expected numeric idle revision, got: " revision
                (:sync/resume revision)
                  match (try-decode-map-as revision 'Number)
                    (:ok rev)
                      Result :ok $ ClientMessage :sync/resume rev
                    (:err _)
                      invalid-message $ str "|Expected numeric resume revision, got: " revision
                (:sync/ack revision)
                  match (try-decode-map-as revision 'Number)
                    (:ok rev)
                      Result :ok $ ClientMessage :sync/ack rev
                    (:err _)
                      invalid-message $ str "|Expected numeric acknowledgement revision, got: " revision
                (:dispatch op)
                  match (decode-operation op)
                    (:ok typed-op)
                      Result :ok $ ClientMessage :dispatch typed-op
                    (:err error) (Result :err error)
                _ $ match (decode-operation message)
                  (:ok typed-op)
                    Result :ok $ ClientMessage :dispatch typed-op
                  (:err error) (Result :err error)
          :schema $ quote $ Fn Input
            -> $ Result ClientMessage MessageDecodeError
            :generics Input
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |decodes-sync-control)
              :code $ quote $ assert=
                Result :ok $ ClientMessage :sync/ack 7
                decode-client-message $ RawEnvelope :sync/ack 7
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-legacy-direct-op)
              :code $ quote $ assert=
                Result :ok $ ClientMessage :dispatch $ Op :effect/ping
                decode-client-message $ Op :effect/ping
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-invalid-revision)
              :code $ quote $ assert= true
                match
                  decode-client-message $ RawEnvelope :sync/active |bad
                  (:err error)
                    match error $
                      :invalid detail
                      starts-with? detail "|Expected numeric active revision"
                  _ false
              :tags $ #{} :server
            %{} 'TestEntry (:name |decodes-named-wire-operation)
              :code $ quote $ assert=
                Result :ok $ ClientMessage :dispatch $ Op :effect/ping
                parse-client-message "|[] :dispatch $ [] :effect/ping"
              :tags $ #{} :server
        'decode-database $ %{} 'CodeEntry
          :code $ quote $ defn decode-database (raw)
            let
                m? $ match
                  try-decode-map-as raw $ Map Tag DataValue
                  (:ok m) (Result :ok m)
                  (:err _)
                    match
                      edn:parse $ format-cirru-edn raw
                      (:ok edn) (edn->tag-map edn)
                      (:err msg) (Result :err msg)
              match m?
                (:err _) (Result :err "|storage.cirru expected Map")
                (:ok m)
                  let
                      today $ get m :today
                      sessions $ get m :sessions
                      users $ get m :users
                      bad-today? $ match today
                        (:none) false
                        (:some v)
                          match v
                            (String _) false
                            _ true
                      bad-sessions? $ match sessions
                        (:none) false
                        (:some v)
                          match v
                            (Map _) false
                            _ true
                      bad-users? $ match users
                        (:none) false
                        (:some v)
                          match v
                            (Map _) false
                            _ true
                    if bad-today? (Result :err "|storage.cirru/:today expected String")
                      if bad-sessions? (Result :err "|storage.cirru/:sessions expected Map")
                        if bad-users? (Result :err "|storage.cirru/:users expected Map")
                          let
                              empty-users $ assert-type ({}) (Map String DataValue)
                              users-res $ match users
                                (:none) (Result :ok empty-users)
                                (:some v)
                                  try-decode-map-as v $ Map String DataValue
                            match users-res
                              (:err detail)
                                Result :err $ str "|storage.cirru/:users " detail
                              (:ok users-map)
                                let
                                    seed $ Result :ok users-map
                                    validated $ fold (map-entries users-map) seed $ fn (acc entry)
                                      match acc
                                        (:err err) (Result :err err)
                                        (:ok ok-map)
                                          let
                                              id $ :key entry
                                              raw-u $ :value entry
                                            match (decode-user-record raw-u)
                                              (:err err)
                                                Result :err $ str |storage.cirru/:users/ id |: err
                                              (:ok u)
                                                if
                                                  = id $ :id u
                                                  Result :ok ok-map
                                                  Result :err $ str |storage.cirru/:users/ id "| :id mismatch"
                                  match validated
                                    (:err err) (Result :err err)
                                    (:ok _)
                                      let
                                          empty-sessions $ assert-type ({}) (Map DataValue DataValue)
                                        Result :ok $ assoc (merge database m) :sessions empty-sessions
          :schema $ quote $ Fn T
            -> $ Result (Map Tag DataValue) String
            :generics T
          :tests $ []
            %{} 'TestEntry (:name |defaults-missing-fields)
              :code $ quote $ assert= true
                match
                  decode-database $ {}
                  (:ok db)
                    and
                      = (Some |2018-08-07) (get db :today)
                      match
                        .unwrap $ get db :users
                        (Map _) true
                        _ false
                      match
                        .unwrap $ get db :sessions
                        (Map m) (empty? m)
                        _ false
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-malformed-fields)
              :code $ quote $ do
                assert= (Result :err "|storage.cirru expected Map") (decode-database None)
                assert= (Result :err "|storage.cirru/:today expected String")
                  decode-database $ {} $ :today 3
                assert= (Result :err "|storage.cirru/:users expected Map")
                  decode-database $ {} $ :users []
                assert= (Result :err "|storage.cirru/:sessions expected Map")
                  decode-database $ {} $ :sessions None
              :tags $ #{} :server
            %{} 'TestEntry (:name |drops-runtime-sessions-but-keeps-users)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert= true $ match
                    decode-database $ {} (:today |2026-09-25)
                      :sessions $ {} $ 1
                        {} $ :user-id |u1
                      :users $ {} $ |u1
                        {} (:id |u1) (:name |Alice)
                    (:ok db)
                      and
                        = (Some |2026-09-25) (get db :today)
                        match
                          .unwrap $ get db :sessions
                          (Map m) (empty? m)
                          _ false
                        = (Some |Alice)
                          read-path db $ [] :users |u1 :name
                    (:err _) false
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |loads-legacy-edn-user-with-nested-nil)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert= true $ let
                      persisted "|{} (:today |2026-09-25) (:sessions ({})) (:users ({} (|u1 ({} (:id |u1) (:name |Alice) (:nickname nil) (:avatar nil) (:password nil) (:notes ({} (|n1 ({} (:id |n1) (:text |hello) (:time 42) (:updated-time nil))))) (:tasks ({} (:working ({} (|t1 ({} (:id |t1) (:text |work) (:detail |) (:pending? false) (:created-time nil))))) (:pending ({})) (:finished ({}))))))))"
                    match
                      decode-database $ edn->data-value $ .unwrap (edn:parse persisted)
                      (:ok db)
                        and
                          = (Some |2026-09-25) (get db :today)
                          match
                            .unwrap $ get db :sessions
                            (Map m) (empty? m)
                            _ false
                          = (Some |Alice)
                            read-path db $ [] :users |u1 :name
                      (:err _) false
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-nested-user-error-on-load)
              :code $ quote $ assert= true
                match
                  decode-database $ {} $ :users
                    {} $ |u1 $ {} (:id |u1) (:name |Alice)
                      :tasks $ {}
                        :working $ {} $ |t1
                          {} (:id |t1) (:text 7) (:detail |) (:pending? false)
                        :pending $ {}
                        :finished $ {}
                  (:err message)
                    starts-with? message "|storage.cirru/:users/u1:decode-map-as failed at $.tasks.working.value.text:"
                  (:ok _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-nonstring-user-key)
              :code $ quote $ assert= true
                match
                  decode-database $ {} $ :users
                    {} $ 7 $ {} (:id |u1) (:name |Alice)
                  (:err message) (starts-with? message "|storage.cirru/:users ")
                  (:ok _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-present-nil-in-original-field-order)
              :code $ quote $ do
                assert= (Result :err "|storage.cirru/:today expected String")
                  decode-database $ {} (:today None) (:sessions 7) (:users false)
                assert= (Result :err "|storage.cirru/:sessions expected Map")
                  decode-database $ {} (:today |) (:sessions None) (:users false)
                assert= (Result :err "|storage.cirru/:users expected Map")
                  decode-database $ {} (:today |)
                    :sessions $ {}
                    :users None
              :tags $ #{} :server
            %{} 'TestEntry (:name |preserves-present-empty-today)
              :code $ quote $ match
                decode-database $ {} $ :today |
                (:ok db)
                  assert= (Some |) (get db :today)
                (:err message) (raise message)
              :tags $ #{} :server
            %{} 'TestEntry (:name |passes-checked-map-to-typed-method-consumer)
              :code $ quote $ let
                  select-extra $ fn (data)
                    fn-type $ Fn (Map Tag DataValue)
                      -> $ Map Tag DataValue
                    data.filter-kv $ fn (key value) (= key :extra)
                match
                  decode-database $ {} (:today |) (:extra 0)
                  (:ok legacy)
                    assert=
                      {} $ :extra 0
                      select-extra legacy
                  (:err message) (raise message)
              :tags $ #{} :server
            %{} 'TestEntry
              :name |preserves-opaque-root-payloads-and-session-clearing
              :code $ quote $ let
                  payloads $ ->
                    assert-type ([]) (List DataValue)
                    append None
                    append false
                    append 0
                    append |
                    append :extra
                each payloads $ fn (payload)
                  fn-type $ Fn DataValue $ -> Unit
                  let
                      base $ assert-type ({}) (Map Tag DataValue)
                      raw $ -> base (assoc :today |) (assoc :extra payload)
                        assoc :sessions $ {} $ 1
                          {} $ :user-id |u1
                        assoc :users $ {}
                    match (decode-database raw)
                      (:ok legacy)
                        do
                          assert= (Some payload) (legacy.get :extra)
                          assert=
                            Some $ {}
                            legacy.get :sessions
                          assert= (Some |) (legacy.get :today)
                          assert= (Some payload) (raw.get :extra)
                      (:err message) (raise message)
                  , &unit
              :tags $ #{} :server
        'decode-finished-task-view $ %{} 'CodeEntry
          :code $ quote $ defn decode-finished-task-view (raw)
            try-decode-map-as
              select-keys raw $ [] :id :text :finished-time
              , FinishedTaskView
          :schema $ quote $ Fn (Map Tag V)
            -> $ Result FinishedTaskView String
            :generics V
          :tests $ []
            %{} 'TestEntry (:name |keeps-only-history-fields)
              :code $ quote $ assert= true
                match
                  decode-finished-task-view $ {} (:id |task-1) (:text |Done) (:finished-time 1735689600000) (:detail |unrelated) (:pending? false) (:created-time None)
                  (:ok task)
                    and
                      = |task-1 $ :id task
                      = |Done $ :text task
                      = 1735689600000 $ :finished-time task
                  (:err _) false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-missing-finished-time)
              :code $ quote $ assert= true
                match
                  decode-finished-task-view $ {} (:id |task-1) (:text |Done)
                  (:err message)
                    and (starts-with? message "|decode-map-as failed at $:") (includes? message "|missing required field :finished-time") (includes? message |FinishedTaskView)
                  (:ok _) false
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-nil-finished-time)
              :code $ quote $ assert= true
                match
                  decode-finished-task-view $ {} (:id |task-1) (:text |Done) (:finished-time None)
                  (:err message) (starts-with? message "|decode-map-as failed at $.finished-time:")
                  (:ok _) false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-string-finished-time)
              :code $ quote $ assert= true
                match
                  decode-finished-task-view $ {} (:id |task-1) (:text |Done) (:finished-time |1735689600000)
                  (:err message) (starts-with? message "|decode-map-as failed at $.finished-time:")
                  (:ok _) false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-numeric-id)
              :code $ quote $ assert= true
                match
                  decode-finished-task-view $ {} (:id 7) (:text |Done) (:finished-time 1735689600000)
                  (:err message) (starts-with? message "|decode-map-as failed at $.id:")
                  (:ok _) false
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-numeric-text)
              :code $ quote $ assert= true
                match
                  decode-finished-task-view $ {} (:id |task-1) (:text 7) (:finished-time 1735689600000)
                  (:err message) (starts-with? message "|decode-map-as failed at $.text:")
                  (:ok _) false
              :tags $ #{} :client
        'decode-note-record $ %{} 'CodeEntry
          :code $ quote $ defn decode-note-record (raw)
            match (try-decode-map-as raw NoteRecord)
              (:ok record) (Result :ok record)
              (:err _)
                match
                  edn:parse $ format-cirru-edn raw
                  (:ok edn)
                    try-decode-map-as
                      strip-none-data $ edn->data-value edn
                      , NoteRecord
                  (:err _) (try-decode-map-as raw NoteRecord)
          :schema $ quote $ Fn T
            -> $ Result NoteRecord String
            :generics T
          :tests $ []
            %{} 'TestEntry (:name |legacy-nil-update-to-option)
              :code $ quote $ assert= true
                match
                  decode-note-record $ {} (:id |n1) (:text |hello) (:time 42) (:updated-time None)
                  (:ok note)
                    and
                      = |n1 $ :id note
                      let
                          expected-none None
                        assert-type expected-none $ Option Number
                        = expected-none $ :updated-time note
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-invalid-time-with-path)
              :code $ quote $ assert= true
                match
                  decode-note-record $ {} (:id |n1) (:text |hello) (:time |bad)
                  (:err message) (starts-with? message "|decode-map-as failed at $.time:")
                  (:ok _) false
              :tags $ #{} :server
        'decode-operation $ %{} 'CodeEntry
          :code $ quote $ defn decode-operation (data)
            let
                op $ if (enum? data)
                  &enum:assoc data 0 $ normalize-enum-head $ &enum:nth data 0
                  , data
              match op
                (:today value)
                  match (try-decode-map-as value 'String)
                    (:ok today)
                      Result :ok $ Op :today today
                    (:err message)
                      invalid-message $ str "|Invalid today operation: " message
                (:session/connect)
                  Result :ok $ Op :session/connect
                (:session/disconnect)
                  Result :ok $ Op :session/disconnect
                (:session/remove-message value)
                  let
                      decoded-id $ match (try-decode-map-as value 'Map)
                        (:ok value-map)
                          match (calcit.core/get value-map :id)
                            (:some id-val) (try-decode-map-as id-val 'String)
                            (:none) (try-decode-map-as None 'String)
                        (:err _) (try-decode-map-as value 'String)
                    match decoded-id
                      (:ok message-id)
                        Result :ok $ Op :session/remove-message message-id
                      (:err message)
                        invalid-message $ str "|Invalid session/remove-message operation: " message
                (:user/log-in value)
                  match
                    try-decode-map-as value $ List String
                    (:ok credentials)
                      if
                        = 2 $ count credentials
                        Result :ok $ Op :user/log-in credentials
                        invalid-message "|Invalid user/log-in operation: expected two credentials"
                    (:err message)
                      invalid-message $ str "|Invalid user/log-in operation: " message
                (:user/sign-up value)
                  match
                    try-decode-map-as value $ List String
                    (:ok credentials)
                      if
                        = 2 $ count credentials
                        Result :ok $ Op :user/sign-up credentials
                        invalid-message "|Invalid user/sign-up operation: expected two credentials"
                    (:err message)
                      invalid-message $ str "|Invalid user/sign-up operation: " message
                (:user/log-out)
                  Result :ok $ Op :user/log-out
                (:router/change value)
                  match (decode-route value)
                    (:ok route)
                      Result :ok $ Op :router/change route
                    (:err message)
                      invalid-message $ str "|Invalid router/change operation: " message
                (:task/create-working value)
                  match (try-decode-map-as value 'String)
                    (:ok text)
                      Result :ok $ Op :task/create-working text
                    (:err message)
                      invalid-message $ str "|Invalid task/create-working operation: " message
                (:task/remove-working value)
                  match (try-decode-map-as value 'String)
                    (:ok task-id)
                      Result :ok $ Op :task/remove-working task-id
                    (:err message)
                      invalid-message $ str "|Invalid task/remove-working operation: " message
                (:task/finish-working value)
                  match (try-decode-map-as value 'String)
                    (:ok task-id)
                      Result :ok $ Op :task/finish-working task-id
                    (:err message)
                      invalid-message $ str "|Invalid task/finish-working operation: " message
                (:task/update-working value)
                  let
                      payload $ .unwrap-or (try-struct->map value) value
                    match (try-decode-map-as payload TaskEdit)
                      (:ok edit)
                        Result :ok $ Op :task/update-working edit
                      (:err message)
                        invalid-message $ str "|Invalid task/update-working operation: " message
                (:task/touch-working value)
                  match (try-decode-map-as value 'String)
                    (:ok task-id)
                      Result :ok $ Op :task/touch-working task-id
                    (:err message)
                      invalid-message $ str "|Invalid task/touch-working operation: " message
                (:task/put-back value)
                  match (try-decode-map-as value 'String)
                    (:ok task-id)
                      Result :ok $ Op :task/put-back task-id
                    (:err message)
                      invalid-message $ str "|Invalid task/put-back operation: " message
                (:task/pend value)
                  match (try-decode-map-as value 'String)
                    (:ok task-id)
                      Result :ok $ Op :task/pend task-id
                    (:err message)
                      invalid-message $ str "|Invalid task/pend operation: " message
                (:note/add value)
                  match (try-decode-map-as value 'String)
                    (:ok text)
                      Result :ok $ Op :note/add text
                    (:err message)
                      invalid-message $ str "|Invalid note/add operation: " message
                (:note/edit value)
                  let
                      payload $ .unwrap-or (try-struct->map value) value
                    match (try-decode-map-as payload NoteEdit)
                      (:ok edit)
                        Result :ok $ Op :note/edit edit
                      (:err message)
                        invalid-message $ str "|Invalid note/edit operation: " message
                (:note/remove value)
                  match (try-decode-map-as value 'String)
                    (:ok note-id)
                      Result :ok $ Op :note/remove note-id
                    (:err message)
                      invalid-message $ str "|Invalid note/remove operation: " message
                (:effect/persist)
                  Result :ok $ Op :effect/persist
                (:effect/ping)
                  Result :ok $ Op :effect/ping
                (:effect/pong)
                  Result :ok $ Op :effect/pong
                (:effect/connect)
                  Result :ok $ Op :effect/connect
                (:states cursor state)
                  match
                    try-decode-map-as cursor $ List app.schema/StateKey
                    (:ok checked-cursor)
                      Result :ok $ Op :states checked-cursor $ decode-map-as state app.schema/DataValue
                    (:err message)
                      invalid-message $ str "|Invalid states cursor: " message
                _ $ invalid-message $ str "|Unknown application operation: " op
          :schema $ quote $ Fn Input
            -> $ Result Op MessageDecodeError
            :generics Input
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |accepts-today-string)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert=
                    Result :ok $ Op :today |2026-09-25
                    decode-operation $ RawEnvelope :today |2026-09-25
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-today-number)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert= true $ result:err? $ decode-operation (RawEnvelope :today 7)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-today-nil)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert= true $ result:err? $ decode-operation (RawEnvelope :today None)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-note-add-string)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert=
                    Result :ok $ Op :note/add |hello
                    decode-operation $ RawEnvelope :note/add |hello
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-note-add-number)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert= true $ result:err? $ decode-operation (RawEnvelope :note/add 7)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-note-add-nil)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert= true $ result:err? $ decode-operation (RawEnvelope :note/add None)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-note-remove-string)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert=
                    Result :ok $ Op :note/remove |note-1
                    decode-operation $ RawEnvelope :note/remove |note-1
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-note-remove-number)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert= true $ result:err? $ decode-operation (RawEnvelope :note/remove 7)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-note-remove-nil)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  assert= true $ result:err? $ decode-operation (RawEnvelope :note/remove None)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-typed-task-text-and-ids)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert=
                      Result :ok $ Op :task/create-working |write-docs
                      decode-operation $ RawEnvelope :task/create-working |write-docs
                    assert=
                      Result :ok $ Op :task/remove-working |task-1
                      decode-operation $ RawEnvelope :task/remove-working |task-1
                    assert=
                      Result :ok $ Op :task/finish-working |task-1
                      decode-operation $ RawEnvelope :task/finish-working |task-1
                    assert=
                      Result :ok $ Op :task/touch-working |task-1
                      decode-operation $ RawEnvelope :task/touch-working |task-1
                    assert=
                      Result :ok $ Op :task/put-back |task-1
                      decode-operation $ RawEnvelope :task/put-back |task-1
                    assert=
                      Result :ok $ Op :task/pend |task-1
                      decode-operation $ RawEnvelope :task/pend |task-1
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-non-string-task-payloads)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert= true $ result:err? $ decode-operation (RawEnvelope :task/create-working None)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :task/remove-working 7)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :task/finish-working None)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :task/touch-working 7)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :task/put-back None)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :task/pend 7)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-typed-credentials)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert=
                      Result :ok $ Op :user/log-in $ [] |Alice |secret
                      decode-operation $ RawEnvelope :user/log-in $ [] |Alice |secret
                    assert=
                      Result :ok $ Op :user/sign-up $ [] |Alice |secret
                      decode-operation $ RawEnvelope :user/sign-up $ [] |Alice |secret
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-malformed-credentials)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :user/log-in $ [] |Alice
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :user/sign-up $ [] |Alice |secret |extra
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :user/log-in $ [] |Alice 7
                    assert= true $ result:err? $ decode-operation (RawEnvelope :user/sign-up None)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-typed-edit-payloads)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert=
                      Result :ok $ Op :task/update-working $ TaskEdit :id |t1 :text |Updated
                      decode-operation $ RawEnvelope :task/update-working $ {} (:id |t1) (:text |Updated)
                    assert=
                      Result :ok $ Op :note/edit $ NoteEdit :id |n1 :text |Updated
                      decode-operation $ RawEnvelope :note/edit $ {} (:id |n1) (:text |Updated)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-malformed-edit-payloads)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :task/update-working $ {} (:id 7) (:text |Updated)
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :task/update-working $ {} $ :id |t1
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :note/edit $ {} (:id |n1) (:text None)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :note/edit None)
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-serialized-edit-structs)
              :code $ quote $ do
                assert=
                  Result :ok $ Op :task/update-working $ TaskEdit :id |t1 :text |Updated
                  decode-operation-edn $ .unwrap $ edn:parse
                    format-cirru-edn $ op-to-wire $ Op :task/update-working (TaskEdit :id |t1 :text |Updated)
                assert=
                  Result :ok $ Op :note/edit $ NoteEdit :id |n1 :text |Updated
                  decode-operation-edn $ .unwrap $ edn:parse
                    format-cirru-edn $ op-to-wire $ Op :note/edit (NoteEdit :id |n1 :text |Updated)
              :tags $ #{} :server
            %{} 'TestEntry (:name |accepts-message-removal-ids)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      expected $ Result :ok $ Op :session/remove-message |m1
                    assert= expected $ decode-operation $ RawEnvelope :session/remove-message |m1
                    assert= expected $ decode-operation $ RawEnvelope :session/remove-message
                      {} (:id |m1) (:token None) (:index 0)
                    assert= expected $ decode-operation-edn $ .unwrap
                      edn:parse $ format-cirru-edn $ op-to-wire (Op :session/remove-message |m1)
                  , &unit
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-invalid-message-removal-ids)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert= true $ result:err? $ decode-operation (RawEnvelope :session/remove-message None)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :session/remove-message 7)
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :session/remove-message $ {}
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :session/remove-message $ {} $ :id None
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :session/remove-message $ {} $ :id 7
                  , &unit
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |router-wire-compatibility)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      route $ Route :notes $ NotesRoute :year 2026 :month 8
                      operation $ Op :router/change route
                    assert= (Result :ok operation)
                      decode-operation $ RawEnvelope :router/change $ {} (:name :notes)
                        :data $ {} (:year 2026) (:month 8)
                    assert= (Result :ok operation)
                      decode-operation-edn $ .unwrap $ edn:parse
                        format-cirru-edn $ op-to-wire operation
                    assert= true $ result:err? $ decode-operation (RawEnvelope :router/change None)
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :router/change $ {} (:name :notes)
                        :data $ {} (:year 2026) (:month -1)
                  , &unit
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |preserves-mixed-state-cursor)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      cursor $ [] :panel |task-1 7
                      state $ ->
                        assert-type ({}) (Map DataValue DataValue)
                        assoc :editing? true
                        assoc :text |Draft
                      operation $ Op :states
                        decode-map-as cursor $ List app.schema/StateKey
                        , state
                    assert= (Result :ok operation)
                      decode-operation $ RawEnvelope :states cursor state
                    assert=
                      Result :ok $ Op :states ([]) None
                      decode-operation $ RawEnvelope :states ([]) None
                  , &unit
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |rejects-non-list-state-cursor)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert= true $ result:err? $ decode-operation (RawEnvelope :states None None)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :states 7 None)
                    assert= true $ result:err? $ decode-operation (RawEnvelope :states |panel None)
                    assert= true $ result:err? $ decode-operation
                      RawEnvelope :states ({}) None
                  , &unit
              :tags $ #{} :client :server
            %{} 'TestEntry (:name |preserves-message-id-decoder-errors)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      check-id! $ fn (value)
                        fn-type $ Fn Dynamic (-> Unit) (:open :decode)
                        match (try-decode-map-as value 'String)
                          (:err message)
                            assert=
                              invalid-message $ str "|Invalid session/remove-message operation: " message
                              decode-operation $ RawEnvelope :session/remove-message $ {} (:id value) (:extra |kept)
                          (:ok _) (raise |Expected-invalid-message-id)
                        , &unit
                    check-id! None
                    check-id! false
                    check-id! 0
                    check-id! true
                    check-id! :invalid
                    check-id! $ []
                    check-id! $ {}
                    match (try-decode-map-as None 'String)
                      (:err message)
                        assert=
                          invalid-message $ str "|Invalid session/remove-message operation: " message
                          decode-operation $ RawEnvelope :session/remove-message $ {}
                      (:ok _) (raise |Expected-missing-message-id)
                    assert=
                      Result :ok $ Op :session/remove-message |
                      decode-operation $ RawEnvelope :session/remove-message |
                    assert=
                      Result :ok $ Op :session/remove-message |
                      decode-operation $ RawEnvelope :session/remove-message $ {} (:id |)
                  , &unit
              :tags $ #{} :client :option-leaf-contract :server
        'decode-operation-edn $ %{} 'CodeEntry
          :code $ quote $ defn decode-operation-edn (edn)
            match edn
              (:list items)
                let
                    len $ &list:count items
                  if (&= len 1)
                    match (&list:nth items 0)
                      (:tag k)
                        match (to-tag k)
                          :session/connect $ Result :ok $ Op :session/connect
                          :session/disconnect $ Result :ok $ Op :session/disconnect
                          :user/log-out $ Result :ok $ Op :user/log-out
                          :effect/persist $ Result :ok $ Op :effect/persist
                          :effect/ping $ Result :ok $ Op :effect/ping
                          :effect/pong $ Result :ok $ Op :effect/pong
                          :effect/connect $ Result :ok $ Op :effect/connect
                          _ $ invalid-message $ str "|Unknown application operation: " edn
                      _ $ invalid-message $ str "|Expected tag op head: " edn
                    if (&= len 2)
                      match (&list:nth items 0)
                        (:tag k)
                          let
                              value $ edn->data-value $ &list:nth items 1
                            match (to-tag k)
                              :today $ match (try-decode-map-as value 'String)
                                (:ok today)
                                  Result :ok $ Op :today today
                                (:err message)
                                  invalid-message $ str "|Invalid today operation: " message
                              :session/remove-message $ let
                                  decoded-id $ match value
                                    (Map m)
                                      match (calcit.core/get m :id)
                                        (:some v) (try-decode-map-as v 'String)
                                        (:none) (try-decode-map-as None 'String)
                                    _ $ try-decode-map-as value 'String
                                match decoded-id
                                  (:ok message-id)
                                    Result :ok $ Op :session/remove-message message-id
                                  (:err message)
                                    invalid-message $ str "|Invalid session/remove-message operation: " message
                              :user/log-in $ match
                                try-decode-map-as value $ List String
                                (:ok credentials)
                                  if
                                    = 2 $ count credentials
                                    Result :ok $ Op :user/log-in credentials
                                    invalid-message "|Invalid user/log-in operation: expected two credentials"
                                (:err message)
                                  invalid-message $ str "|Invalid user/log-in operation: " message
                              :user/sign-up $ match
                                try-decode-map-as value $ List String
                                (:ok credentials)
                                  if
                                    = 2 $ count credentials
                                    Result :ok $ Op :user/sign-up credentials
                                    invalid-message "|Invalid user/sign-up operation: expected two credentials"
                                (:err message)
                                  invalid-message $ str "|Invalid user/sign-up operation: " message
                              :router/change $ match (decode-route value)
                                (:ok route)
                                  Result :ok $ Op :router/change route
                                (:err message)
                                  invalid-message $ str "|Invalid router/change operation: " message
                              :task/create-working $ match (try-decode-map-as value 'String)
                                (:ok text)
                                  Result :ok $ Op :task/create-working text
                                (:err message)
                                  invalid-message $ str "|Invalid task/create-working operation: " message
                              :task/remove-working $ match (try-decode-map-as value 'String)
                                (:ok task-id)
                                  Result :ok $ Op :task/remove-working task-id
                                (:err message)
                                  invalid-message $ str "|Invalid task/remove-working operation: " message
                              :task/finish-working $ match (try-decode-map-as value 'String)
                                (:ok task-id)
                                  Result :ok $ Op :task/finish-working task-id
                                (:err message)
                                  invalid-message $ str "|Invalid task/finish-working operation: " message
                              :task/update-working $ match (try-decode-map-as value TaskEdit)
                                (:ok edit)
                                  Result :ok $ Op :task/update-working edit
                                (:err message)
                                  invalid-message $ str "|Invalid task/update-working operation: " message
                              :task/touch-working $ match (try-decode-map-as value 'String)
                                (:ok task-id)
                                  Result :ok $ Op :task/touch-working task-id
                                (:err message)
                                  invalid-message $ str "|Invalid task/touch-working operation: " message
                              :task/put-back $ match (try-decode-map-as value 'String)
                                (:ok task-id)
                                  Result :ok $ Op :task/put-back task-id
                                (:err message)
                                  invalid-message $ str "|Invalid task/put-back operation: " message
                              :task/pend $ match (try-decode-map-as value 'String)
                                (:ok task-id)
                                  Result :ok $ Op :task/pend task-id
                                (:err message)
                                  invalid-message $ str "|Invalid task/pend operation: " message
                              :note/add $ match (try-decode-map-as value 'String)
                                (:ok text)
                                  Result :ok $ Op :note/add text
                                (:err message)
                                  invalid-message $ str "|Invalid note/add operation: " message
                              :note/edit $ match (try-decode-map-as value NoteEdit)
                                (:ok edit)
                                  Result :ok $ Op :note/edit edit
                                (:err message)
                                  invalid-message $ str "|Invalid note/edit operation: " message
                              :note/remove $ match (try-decode-map-as value 'String)
                                (:ok note-id)
                                  Result :ok $ Op :note/remove note-id
                                (:err message)
                                  invalid-message $ str "|Invalid note/remove operation: " message
                              _ $ invalid-message $ str "|Unknown application operation: " edn
                        _ $ invalid-message $ str "|Expected tag op head: " edn
                      invalid-message $ str "|Invalid op wire list: " edn
              _ $ invalid-message $ str "|Expected op wire list: " edn
          :schema $ quote $ Fn EdnValue
            -> $ Result Op MessageDecodeError
            :open :decode
        'decode-route $ %{} 'CodeEntry
          :code $ quote $ defn decode-route (raw)
            match (try-decode-map-as raw Route)
              (:ok route)
                match route
                  (:home)
                    Result :ok $ Route :home
                  (:profile)
                    Result :ok $ Route :profile
                  (:history h)
                    if
                      and
                        >= (:week h) 1
                        <= (:week h) 53
                        =
                          round $ :year h
                          :year h
                        =
                          round $ :week h
                          :week h
                      Result :ok $ Route :history h
                      Result :err |Invalid-history-range
                  (:notes n)
                    if
                      and
                        >= (:month n) 0
                        <= (:month n) 11
                        =
                          round $ :year n
                          :year n
                        =
                          round $ :month n
                          :month n
                      Result :ok $ Route :notes n
                      Result :err |Invalid-notes-range
              (:err _) (decode-route-map raw)
          :schema $ quote $ Fn Input
            -> $ Result Route String
            :generics Input
            :open :decode
          :tests $ [] $ %{} 'TestEntry (:name |validates-route-shapes)
            :code $ quote $ do
              assert=
                Result :ok $ Route :home
                decode-route $ {} $ :name :home
              assert= true $ result:ok? $ decode-route
                {} (:name :notes)
                  :data $ {} (:year 2026) (:month 8)
              assert= true $ result:err? $ decode-route
                {} (:name :notes)
                  :data $ {} (:year 2026) (:month 12)
              assert= true $ result:err? $ decode-route
                {} (:name :history)
                  :data $ {}
              assert= true $ result:err? $ decode-route
                {} $ :name :unknown
              assert= true $ result:err? $ decode-route None
            :tags $ #{} :server
        'decode-route-map $ %{} 'CodeEntry
          :code $ quote $ defn decode-route-map (raw)
            match
              try-decode-map-as raw $ Map Tag Dynamic
              (:err _) (Result :err |Expected-route-map)
              (:ok data)
                match (calcit.core/get data :name)
                  (:some selected-route-name)
                    match selected-route-name
                      :home $ Result :ok $ Route :home
                      :profile $ Result :ok $ Route :profile
                      :history $ match
                        match (calcit.core/get data :data)
                          (:some value) (try-decode-map-as value HistoryRoute)
                          (:none) (try-decode-map-as None HistoryRoute)
                        (:ok route)
                          if
                            and
                              >= (:week route) 1
                              <= (:week route) 53
                              =
                                round $ :year route
                                :year route
                              =
                                round $ :week route
                                :week route
                            Result :ok $ Route :history route
                            Result :err |Invalid-history-range
                        (:err message) (Result :err message)
                      :notes $ match
                        match (calcit.core/get data :data)
                          (:some value) (try-decode-map-as value NotesRoute)
                          (:none) (try-decode-map-as None NotesRoute)
                        (:ok route)
                          if
                            and
                              >= (:month route) 0
                              <= (:month route) 11
                              =
                                round $ :year route
                                :year route
                              =
                                round $ :month route
                                :month route
                            Result :ok $ Route :notes route
                            Result :err |Invalid-notes-range
                        (:err message) (Result :err message)
                      _ $ Result :err |Unknown-route
                  (:none) (Result :err |Unknown-route)
          :schema $ quote $ Fn Input
            -> $ Result Route String
            :generics Input
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |preserves-absent-route-payload-errors)
              :code $ quote $ do
                match (try-decode-map-as None HistoryRoute)
                  (:err message)
                    assert= (Result :err message)
                      decode-route-map $ {} $ :name :history
                  (:ok _) (raise |Expected-history-payload-error)
                match (try-decode-map-as None NotesRoute)
                  (:err message)
                    assert= (Result :err message)
                      decode-route-map $ {} $ :name :notes
                  (:ok _) (raise |Expected-notes-payload-error)
                assert=
                  Result :ok $ Route :history $ HistoryRoute :year 2026 :week 1 :start |2026-01-01 :end |2026-01-07
                  decode-route-map $ {} (:name :history)
                    :data $ {} (:year 2026) (:week 1) (:start |2026-01-01) (:end |2026-01-07)
                assert=
                  Result :ok $ Route :notes $ NotesRoute :year 2026 :month 0
                  decode-route-map $ {} (:name :notes)
                    :data $ {} (:year 2026) (:month 0)
              :tags $ #{} :client :option-consumer-contract :server
            %{} 'TestEntry (:name |preserves-invalid-route-payload-errors)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      check-payload! $ fn (value)
                        fn-type $ Fn Dynamic (-> Unit) (:open :decode)
                        match (try-decode-map-as value HistoryRoute)
                          (:err message)
                            assert= (Result :err message)
                              decode-route-map $ {} (:name :history) (:data value)
                          (:ok _) (raise |Expected-history-payload-error)
                        match (try-decode-map-as value NotesRoute)
                          (:err message)
                            assert= (Result :err message)
                              decode-route-map $ {} (:name :notes) (:data value)
                          (:ok _) (raise |Expected-notes-payload-error)
                        , &unit
                    check-payload! None
                    check-payload! false
                    check-payload! 0
                    check-payload! |
                    check-payload! :invalid
                    check-payload! $ []
                    check-payload! $ {}
                  , &unit
              :tags $ #{} :client :option-consumer-contract :server
            %{} 'TestEntry (:name |preserves-route-name-selection)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      check-name! $ fn (value)
                        fn-type $ Fn Dynamic (-> Unit) (:open :decode)
                        assert= (Result :err |Unknown-route)
                          decode-route-map $ {} $ :name value
                        , &unit
                    assert= (Result :err |Unknown-route)
                      decode-route-map $ {}
                    check-name! None
                    check-name! false
                    check-name! 0
                    check-name! |
                    check-name! |home
                    check-name! :unknown
                    check-name! $ []
                    check-name! $ {}
                    assert=
                      Result :ok $ Route :home
                      decode-route-map $ {} (:name :home) (:data 7)
                    assert=
                      Result :ok $ Route :profile
                      decode-route-map $ {} (:name :profile) (:data false)
                  , &unit
              :tags $ #{} :client :option-condition-contract :server
        'decode-server-message $ %{} 'CodeEntry
          :code $ quote $ defn decode-server-message (data)
            if (enum? data)
              if
                = (enum-definition data) (Some EdnValue)
                decode-server-message-edn $ decode-map-as data 'EdnValue
                let
                    message $ &enum:assoc data 0 $ normalize-enum-head (&enum:nth data 0)
                  match message
                    (:snapshot revision store)
                      match (try-decode-map-as revision 'Number)
                        (:ok rev)
                          match (try-decode-map-as store 'Map)
                            (:ok store-map)
                              match
                                try-decode-map-as store-map $ Map Tag app.schema/DataValue
                                (:ok decoded-store)
                                  Result :ok $ ServerMessage :snapshot rev decoded-store
                                (:err reason)
                                  invalid-message $ str "|Invalid snapshot envelope: " reason
                            (:err _)
                              invalid-message $ str "|Invalid snapshot envelope: " message
                        (:err _)
                          invalid-message $ str "|Invalid snapshot envelope: " message
                    (:patch base-revision revision changes)
                      match (try-decode-map-as base-revision 'Number)
                        (:ok base-rev)
                          match (try-decode-map-as revision 'Number)
                            (:ok rev)
                              match
                                try-decode-map-as changes $ List recollect.edn-diff/TwigChange
                                (:ok decoded-list)
                                  Result :ok $ ServerMessage :patch base-rev rev decoded-list
                                (:err reason)
                                  invalid-message $ str "|Invalid patch envelope: " reason
                            (:err _)
                              invalid-message $ str "|Invalid patch envelope: " message
                        (:err _)
                          invalid-message $ str "|Invalid patch envelope: " message
                    (:effect/pong)
                      Result :ok $ ServerMessage :effect/pong
                    _ $ invalid-message $ str "|Unknown server message: " message
              invalid-message $ str "|Unknown server message: " data
          :schema $ quote $ Fn Input
            -> $ Result ServerMessage MessageDecodeError
            :generics Input
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |decodes-pong)
              :code $ quote $ assert=
                Result :ok $ ServerMessage :effect/pong
                decode-server-message $ RawEnvelope :effect/pong
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-invalid-patch-payload)
              :code $ quote $ assert= true
                match
                  decode-server-message $ RawEnvelope :patch 1 2 :bad
                  (:err error)
                    match error $
                      :invalid detail
                      starts-with? detail "|Invalid patch envelope"
                  _ false
              :tags $ #{} :client
            %{} 'TestEntry (:name |decodes-named-wire-pong)
              :code $ quote $ assert=
                Result :ok $ ServerMessage :effect/pong
                decode-server-message $ .unwrap $ edn:parse "|[] :effect/pong"
              :tags $ #{} :client
            %{} 'TestEntry (:name |validates-nominal-patch-list)
              :code $ quote $ assert=
                Result :ok $ ServerMessage :patch 3 4 $ []
                  edn-diff/TwigChange :replace $ edn-diff/TwigVal :number 1
                decode-server-message $ ServerMessage :patch 3 4 $ []
                  edn-diff/TwigChange :replace $ edn-diff/TwigVal :number 1
              :tags $ #{} :client
            %{} 'TestEntry (:name |decodes-snapshot-map)
              :code $ quote $ do
                assert=
                  Result :ok $ ServerMessage :snapshot 2 $ {} (:a 1)
                  decode-server-message $ ServerMessage :snapshot 2 $ {} (:a 1)
                assert= true $ result:err? $ decode-server-message
                  RawEnvelope :snapshot 2 $ {} $ |unexpected 1
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-non-nominal-change)
              :code $ quote $ assert= true
                result:err? $ decode-server-message $ RawEnvelope :patch 3 4
                  [] $ RawEnvelope :replace 1
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-non-enum-patch-elements)
              :code $ quote $ do
                assert= true $ result:err? $ decode-server-message
                  RawEnvelope :patch 1 2 $ [] 1
                assert= true $ result:err? $ decode-server-message
                  RawEnvelope :patch 1 2 $ [] None
                assert= true $ result:err? $ decode-server-message
                  RawEnvelope :patch 1 2 $ [] $ {} (:kind :replace)
              :tags $ #{} :client
            %{} 'TestEntry (:name |accepts-recursive-nominal-patch)
              :code $ quote $ let
                  change $ edn-diff/TwigChange :update (edn-diff/TwigKey :tag |profile)
                    edn-diff/TwigChange :replace $ edn-diff/TwigVal :map $ []
                      edn-diff/twig-entry-tag |name $ edn-diff/TwigVal :string |Ada
                  message $ ServerMessage :patch 1 2 $ [] change
                assert= (Result :ok message) (decode-server-message message)
              :tags $ #{} :client
            %{} 'TestEntry (:name |rejects-wrong-nominal-patch-element)
              :code $ quote $ assert= true
                result:err? $ decode-server-message $ RawEnvelope :patch 1 2
                  [] $ MessageDecodeError :invalid |not-a-change
              :tags $ #{} :client
            %{} 'TestEntry (:name |decodes-edn-patch-wire-frame)
              :code $ quote $ assert=
                Result :ok $ ServerMessage :patch 1 2 $ []
                  edn-diff/TwigChange :assoc (edn-diff/TwigKey :tag |value) (edn-diff/TwigVal :number 2)
                decode-server-message $ .unwrap $ edn:parse "|[] :patch 1 2 $ [] ([] :assoc :value 2)"
              :tags $ #{} :client
        'decode-server-message-edn $ %{} 'CodeEntry
          :code $ quote $ defn decode-server-message-edn (data)
            match data
              (:list items)
                let
                    len $ &list:count items
                  if (&= len 1)
                    match (&list:nth items 0)
                      (:tag kind)
                        if (= kind |effect/pong)
                          Result :ok $ ServerMessage :effect/pong
                          invalid-message $ str "|Unknown server message: " data
                      _ $ invalid-message $ str "|Unknown server message: " data
                    if (&= len 3)
                      match (&list:nth items 0)
                        (:tag kind)
                          if (= kind |snapshot)
                            match (&list:nth items 1)
                              (:number revision)
                                match
                                  edn->tag-map $ &list:nth items 2
                                  (:ok decoded-store)
                                    Result :ok $ ServerMessage :snapshot revision decoded-store
                                  (:err reason)
                                    invalid-message $ str "|Invalid snapshot envelope: " reason
                              _ $ invalid-message $ str "|Invalid snapshot envelope: " data
                            invalid-message $ str "|Unknown server message: " data
                        _ $ invalid-message $ str "|Unknown server message: " data
                      if (&= len 4)
                        match (&list:nth items 0)
                          (:tag kind)
                            if (= kind |patch)
                              match (&list:nth items 1)
                                (:number base-revision)
                                  match (&list:nth items 2)
                                    (:number revision)
                                      match (&list:nth items 3)
                                        (:list raw-changes)
                                          match (edn-diff/edn->twig-changes raw-changes)
                                            (:ok decoded-list)
                                              Result :ok $ ServerMessage :patch base-revision revision decoded-list
                                            (:err reason)
                                              invalid-message $ str "|Invalid patch envelope: " reason
                                        _ $ invalid-message $ str "|Invalid patch envelope: " data
                                    _ $ invalid-message $ str "|Invalid patch envelope: " data
                                _ $ invalid-message $ str "|Invalid patch envelope: " data
                              invalid-message $ str "|Unknown server message: " data
                          _ $ invalid-message $ str "|Unknown server message: " data
                        invalid-message $ str "|Unknown server message: " data
              _ $ invalid-message $ str "|Unknown server message: " data
          :schema $ quote $ Fn EdnValue
            -> $ Result ServerMessage MessageDecodeError
        'decode-task-record $ %{} 'CodeEntry
          :code $ quote $ defn decode-task-record (raw)
            match (try-decode-map-as raw TaskRecord)
              (:ok record) (Result :ok record)
              (:err _)
                match
                  edn:parse $ format-cirru-edn raw
                  (:ok edn)
                    try-decode-map-as
                      strip-none-data $ edn->data-value edn
                      , TaskRecord
                  (:err _) (try-decode-map-as raw TaskRecord)
          :schema $ quote $ Fn T
            -> $ Result TaskRecord String
            :generics T
          :tests $ []
            %{} 'TestEntry (:name |legacy-nil-time-to-option)
              :code $ quote $ assert= true
                match
                  decode-task-record $ {} (:id |x) (:text |ok) (:detail |) (:pending? false) (:created-time None) (:touched-time None) (:finished-time None) (:archived-time None)
                  (:ok task)
                    and
                      = |x $ :id task
                      let
                          expected-none None
                        assert-type expected-none $ Option Number
                        = expected-none $ :created-time task
                      let
                          expected-none None
                        assert-type expected-none $ Option Number
                        = expected-none $ :archived-time task
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-invalid-text-with-path)
              :code $ quote $ assert= true
                match
                  decode-task-record $ {} (:id |x) (:text 3) (:detail |) (:pending? false)
                  (:err message) (starts-with? message "|decode-map-as failed at $.text:")
                  (:ok _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |missing-times-become-none)
              :code $ quote $ assert= true
                match
                  decode-task-record $ {} (:id |x) (:text |ok) (:detail |) (:pending? false)
                  (:ok task)
                    and
                      let
                          expected-none None
                        assert-type expected-none $ Option Number
                        = expected-none $ :created-time task
                      let
                          expected-none None
                        assert-type expected-none $ Option Number
                        = expected-none $ :touched-time task
                      let
                          expected-none None
                        assert-type expected-none $ Option Number
                        = expected-none $ :finished-time task
                      let
                          expected-none None
                        assert-type expected-none $ Option Number
                        = expected-none $ :archived-time task
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-missing-id-with-path)
              :code $ quote $ assert= true
                match
                  decode-task-record $ {} (:text |ok) (:detail |) (:pending? false)
                  (:err message)
                    and (starts-with? message "|decode-map-as failed at $:") (includes? message "|missing required field :id") (includes? message |TaskRecord)
                  (:ok _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-unknown-field)
              :code $ quote $ assert= true
                match
                  decode-task-record $ {} (:id |x) (:text |ok) (:detail |) (:pending? false) (:surprise 1)
                  (:err message)
                    and (starts-with? message "|decode-map-as failed at $:") (includes? message "|field :surprise") (includes? message |TaskRecord)
                  (:ok _) false
              :tags $ #{} :server
        'decode-user-record $ %{} 'CodeEntry
          :code $ quote $ defn decode-user-record (raw)
            match (try-decode-map-as raw UserRecord)
              (:ok record) (Result :ok record)
              (:err _)
                let
                    base-map? $ match
                      try-decode-map-as raw $ Map Tag DataValue
                      (:ok m) (Result :ok m)
                      (:err _)
                        match
                          edn:parse $ format-cirru-edn raw
                          (:ok edn) (edn->tag-map edn)
                          (:err msg) (Result :err msg)
                  match base-map?
                    (:err _) (try-decode-map-as raw UserRecord)
                    (:ok m)
                      let
                          empty-m $ assert-type ({}) (Map DataValue DataValue)
                          empty-tasks $ -> empty-m (assoc :working empty-m) (assoc :pending empty-m) (assoc :finished empty-m)
                          cleaned $ filter-map-kv m $ fn (k val)
                            match val
                              (Option o)
                                match o
                                  (:none) (MapEntryDecision :drop)
                                  (:some inner)
                                    MapEntryDecision :keep k $ strip-none-data inner
                              _ $ MapEntryDecision :keep k $ strip-none-data val
                          with-tasks $ match (get cleaned :tasks)
                            (:none) (assoc cleaned :tasks empty-tasks)
                            (:some _) cleaned
                          with-notes $ match (get with-tasks :notes)
                            (:none) (assoc with-tasks :notes empty-m)
                            (:some _) with-tasks
                        try-decode-map-as with-notes UserRecord
          :schema $ quote $ Fn T
            -> $ Result UserRecord String
            :generics T
          :tests $ []
            %{} 'TestEntry (:name |defaults-legacy-optional-fields)
              :code $ quote $ assert= true
                match
                  decode-user-record $ {} (:id |u1) (:name |Alice) (:nickname None) (:avatar None) (:password None)
                  (:ok user)
                    and
                      = |u1 $ :id user
                      let
                          expected-none None
                        assert-type expected-none $ Option String
                        = expected-none $ :password user
                      let
                          expected-none None
                        assert-type expected-none $ Option String
                        = expected-none $ :nickname user
                      empty? $ :notes user
                      empty? $ :working $ :tasks user
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |migrates-nested-legacy-task)
              :code $ quote $ assert= true
                match
                  decode-user-record $ {} (:id |u1) (:name |Alice)
                    :tasks $ {}
                      :working $ {} $ |t1
                        {} (:id |t1) (:text |work) (:detail |) (:pending? false) (:created-time None)
                      :pending $ {}
                      :finished $ {}
                  (:ok user)
                    let
                        expected-none None
                      assert-type expected-none $ Option Number
                      = expected-none $ :created-time $ .unwrap
                        calcit.core/get
                          :working $ :tasks user
                          , |t1
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |migrates-nested-legacy-note)
              :code $ quote $ assert= true
                match
                  decode-user-record $ {} (:id |u1) (:name |Alice)
                    :notes $ {} $ |n1
                      {} (:id |n1) (:text |hello) (:time 42) (:updated-time None)
                  (:ok user)
                    let
                        expected-none None
                      assert-type expected-none $ Option Number
                      = expected-none $ :updated-time $ .unwrap
                        calcit.core/get (:notes user) |n1
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-bad-nested-task-with-path)
              :code $ quote $ assert= true
                match
                  decode-user-record $ {} (:id |u1) (:name |Alice)
                    :tasks $ {}
                      :working $ {} $ |t1
                        {} (:id |t1) (:text 7) (:detail |) (:pending? false)
                      :pending $ {}
                      :finished $ {}
                  (:err message)
                    starts-with? message "|decode-map-as failed at $.tasks.working.value.text:"
                  (:ok _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |typed-edn-roundtrip)
              :code $ quote $ assert= true
                match
                  decode-user-record $ {} (:id |u1) (:name |Alice)
                  (:ok user)
                    match
                      try-parse-cirru-edn-as (format-cirru-edn user) UserRecord
                      (:ok again)
                        = |u1 $ :id again
                      (:err _) false
                  (:err _) false
              :tags $ #{} :server
        'edn->data-value $ %{} 'CodeEntry
          :code $ quote $ defn edn->data-value (v)
            match v
              (:nil) None
              (:bool b) b
              (:number n) n
              (:string s) s
              (:tag t) (to-tag t)
              (:symbol s) s
              (:list items) (map items edn->data-value)
              (:set items)
                map (.to-list items) edn->data-value
              (:map m)
                let
                    init $ assert-type ({}) (Map DataValue DataValue)
                  foldl (map-entries m) init $ fn (acc pair)
                    assoc acc
                      edn->data-value $ :key pair
                      edn->data-value $ :value pair
          :schema $ quote $ Fn EdnValue (-> DataValue)
        'edn->tag-map $ %{} 'CodeEntry
          :code $ quote $ defn edn->tag-map (v)
            match v
              (:map m)
                let
                    init $ Result :ok $ assert-type ({}) (Map Tag DataValue)
                  foldl (map-entries m) init $ fn (acc pair)
                    match acc
                      (:err reason) (Result :err reason)
                      (:ok current)
                        match (:key pair)
                          (:tag k)
                            Result :ok $ assoc current (to-tag k)
                              edn->data-value $ :value pair
                          _ $ Result :err $ str "|Expected tag key in map, got: " |non-tag
              _ $ Result :err "|Expected map value"
          :schema $ quote $ Fn EdnValue
            -> $ Result (Map Tag DataValue) String
        'empty-database $ %{} 'CodeEntry
          :code $ quote $ def empty-database
            DatabaseRecord :today |2018-08-07 :users ({}) :sessions $ {}
          :schema $ quote DatabaseRecord
        'format-server-patch $ %{} 'CodeEntry
          :code $ quote $ defn format-server-patch (base-revision revision changes)
            str "|[] :patch " base-revision "| " revision "| $ [] " $ edn-diff/join-spaces $ edn-diff/fmt-change-list changes 0 (&list:count changes) ([])
          :schema $ quote $ Fn Number Number (List edn-diff/TwigChange) (-> String)
        'format-server-snapshot $ %{} 'CodeEntry
          :code $ quote $ defn format-server-snapshot (revision view)
            str "|[] :snapshot " revision "| " $ edn-diff/fmt-twig-val view
          :schema $ quote $ Fn Number edn-diff/TwigVal (-> String)
        'history-route->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn history-route->twig-val (hr)
            edn-diff/twig-fields $ []
              edn-diff/twig-field :year $ edn-diff/num->twig-val $ :year hr
              edn-diff/twig-field :week $ edn-diff/num->twig-val $ :week hr
              edn-diff/twig-field :start $ edn-diff/str->twig-val $ :start hr
              edn-diff/twig-field :end $ edn-diff/str->twig-val $ :end hr
          :schema $ quote $ Fn HistoryRoute (-> edn-diff/TwigVal)
        'invalid-message $ %{} 'CodeEntry
          :code $ quote $ defn invalid-message (detail)
            Result :err $ MessageDecodeError :invalid detail
          :schema $ quote $ Fn String
            -> $ Result T MessageDecodeError
            :generics T
          :tests $ [] $ %{} 'TestEntry (:name |preserves-error-payload)
            :code $ quote $ let
                result $ invalid-message |invalid-envelope
              assert-type result $ Result Number MessageDecodeError
              match result
                (:ok _) (raise |Expected-decode-error)
                (:err error)
                  assert= (MessageDecodeError :invalid |invalid-envelope) error
            :tags $ #{} :client :server
        'load-database $ %{} 'CodeEntry
          :code $ quote $ defn load-database (raw)
            match (decode-database raw)
              (:err message) (Result :err message)
              (:ok legacy)
                let
                    today $ match (get legacy :today)
                      (:some v) (decode-map-as v 'String)
                      (:none) (decode-map-as None 'String)
                    users $ match (get legacy :users)
                      (:some v)
                        decode-map-as v $ Map String DataValue
                      (:none)
                        assert-type ({}) (Map String DataValue)
                    seed $ assert-type
                      Result :ok $ {}
                      Result (Map String UserRecord) String
                    decoded $ fold (map-entries users) seed $ fn (acc entry)
                      match acc
                        (:err message) (Result :err message)
                        (:ok result)
                          let
                              id $ :key entry
                              raw-user $ :value entry
                            match (decode-user-record raw-user)
                              (:ok user)
                                Result :ok $ .assoc result id user
                              (:err message)
                                Result :err $ str |storage.cirru/:users/ id |: message
                  match decoded
                    (:err message) (Result :err message)
                    (:ok records)
                      Result :ok $ DatabaseRecord :today today :users records :sessions $ {}
          :schema $ quote $ Fn T
            -> $ Result DatabaseRecord String
            :generics T
          :tests $ []
            %{} 'TestEntry (:name |empty-legacy)
              :code $ quote $ assert= (Result :ok empty-database)
                load-database $ {}
              :tags $ #{} :server
            %{} 'TestEntry (:name |legacy-round-trip)
              :code $ quote $ let
                  db $ struct-with (test-database)
                    :sessions $ {}
                  text $ format-cirru-edn $ database-to-map db
                assert= (Result :ok db)
                  load-database $ edn->data-value $ .unwrap (edn:parse text)
              :tags $ #{} :server
            %{} 'TestEntry
              :name |ignores-extra-legacy-metadata-without-mutating-input
              :code $ quote $ let
                  db $ struct-with (test-database)
                    :sessions $ {}
                  raw $ assoc (database-to-map db) :extra 7
                assert= (Result :ok db) (load-database raw)
                assert= (Some 7) (get raw :extra)
              :tags $ #{} :server
            %{} 'TestEntry (:name |preserves-validation-error-order)
              :code $ quote $ do
                assert= (Result :err "|storage.cirru/:today expected String")
                  load-database $ {} (:today 0) (:sessions None) (:users false)
                assert= (Result :err "|storage.cirru/:sessions expected Map")
                  load-database $ {} (:today |) (:sessions None) (:users false)
                assert= (Result :err "|storage.cirru/:users expected Map")
                  load-database $ {} (:today |)
                    :sessions $ {}
                    :users false
              :tags $ #{} :server
        'new-session $ %{} 'CodeEntry
          :code $ quote $ defn new-session (sid)
            SessionRecord :id sid :user-id None :nickname None :router (Route :home) :messages $ {}
          :schema $ quote $ Fn Number (-> SessionRecord)
        'normalize-enum-head $ %{} 'CodeEntry
          :code $ quote $ defn normalize-enum-head (head)
            match (try-decode-map-as head 'Tag)
              (:ok t) t
              (:err _)
                to-tag $ str head
          :schema $ quote $ Fn T (-> Tag) (:generics T) (:open :decode)
        'note $ %{} 'CodeEntry
          :code $ quote $ def note
            {} (:id None) (:time None) (:updated-time None) (:text None)
          :schema $ quote $ Map Tag DataValue
        'note-record->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn note-record->twig-val (note)
            let
                base $ []
                  edn-diff/twig-field :id $ edn-diff/str->twig-val $ :id note
                  edn-diff/twig-field :text $ edn-diff/str->twig-val $ :text note
                  edn-diff/twig-field :time $ edn-diff/num->twig-val $ :time note
              edn-diff/twig-fields $ match (:updated-time note)
                (:none) base
                (:some t)
                  append base $ edn-diff/twig-field :updated-time $ edn-diff/num->twig-val t
          :schema $ quote $ Fn NoteRecord (-> edn-diff/TwigVal)
        'note-to-map $ %{} 'CodeEntry
          :code $ quote $ defn note-to-map (note)
            let
                base $ assert-type ({}) (Map Tag DataValue)
                m $ -> base
                  assoc :id $ :id note
                  assoc :text $ :text note
                  assoc :time $ :time note
              assoc-opt-num m :updated-time $ :updated-time note
          :schema $ quote $ Fn NoteRecord
            -> $ Map Tag DataValue
        'notes-route->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn notes-route->twig-val (nr)
            edn-diff/twig-fields $ []
              edn-diff/twig-field :year $ edn-diff/num->twig-val $ :year nr
              edn-diff/twig-field :month $ edn-diff/num->twig-val $ :month nr
          :schema $ quote $ Fn NotesRoute (-> edn-diff/TwigVal)
        'notification-record->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn notification-record->twig-val (n)
            edn-diff/twig-fields $ []
              edn-diff/twig-field :id $ edn-diff/str->twig-val $ :id n
              edn-diff/twig-field :text $ edn-diff/str->twig-val $ :text n
          :schema $ quote $ Fn NotificationRecord (-> edn-diff/TwigVal)
        'op-to-wire $ %{} 'CodeEntry
          :code $ quote $ defn op-to-wire (op)
            match op
              (:today text) (wire-pair-list :today text)
              (:session/connect) (wire-tag-list :session/connect)
              (:session/disconnect) (wire-tag-list :session/disconnect)
              (:session/remove-message id) (wire-pair-list :session/remove-message id)
              (:user/log-in pair) (wire-pair-list :user/log-in pair)
              (:user/sign-up pair) (wire-pair-list :user/sign-up pair)
              (:user/log-out) (wire-tag-list :user/log-out)
              (:router/change route)
                let
                    base $ assert-type ({}) (Map DataValue DataValue)
                    route-map $ match route
                      (:home) (assoc base :name :home)
                      (:profile) (assoc base :name :profile)
                      (:history data)
                        let
                            sub $ -> base
                              assoc :year $ :year data
                              assoc :week $ :week data
                          -> base (assoc :name :history) (assoc :data sub)
                      (:notes data)
                        let
                            sub $ -> base
                              assoc :year $ :year data
                              assoc :month $ :month data
                          -> base (assoc :name :notes) (assoc :data sub)
                  wire-pair-list :router/change route-map
              (:task/create-working text) (wire-pair-list :task/create-working text)
              (:task/remove-working id) (wire-pair-list :task/remove-working id)
              (:task/finish-working id) (wire-pair-list :task/finish-working id)
              (:task/update-working edit)
                let
                    base $ assert-type ({}) (Map DataValue DataValue)
                    m $ -> base
                      assoc :id $ :id edit
                      assoc :text $ :text edit
                  wire-pair-list :task/update-working m
              (:task/touch-working id) (wire-pair-list :task/touch-working id)
              (:task/put-back id) (wire-pair-list :task/put-back id)
              (:task/pend id) (wire-pair-list :task/pend id)
              (:note/add text) (wire-pair-list :note/add text)
              (:note/edit edit)
                let
                    base $ assert-type ({}) (Map DataValue DataValue)
                    m $ -> base
                      assoc :id $ :id edit
                      assoc :text $ :text edit
                  wire-pair-list :note/edit m
              (:note/remove id) (wire-pair-list :note/remove id)
              (:effect/persist) (wire-tag-list :effect/persist)
              (:effect/ping) (wire-tag-list :effect/ping)
              (:effect/pong) (wire-tag-list :effect/pong)
              (:effect/connect) (wire-tag-list :effect/connect)
              (:states _ _) (wire-tag-list :effect/ping)
          :schema $ quote $ Fn Op
            -> $ List DataValue
        'parse-client-message $ %{} 'CodeEntry
          :code $ quote $ defn parse-client-message (raw)
            match (edn:parse raw)
              (:err reason)
                invalid-message $ str "|Invalid client message EDN: " reason
              (:ok edn)
                match edn
                  (:list items)
                    let
                        len $ &list:count items
                      if (&= len 2)
                        match (&list:nth items 0)
                          (:tag kind)
                            cond
                                = kind |sync/active
                                match (&list:nth items 1)
                                  (:number rev)
                                    Result :ok $ ClientMessage :sync/active rev
                                  _ $ invalid-message $ str "|Expected numeric active revision: " edn
                              (= kind |sync/heartbeat)
                                match (&list:nth items 1)
                                  (:number rev)
                                    Result :ok $ ClientMessage :sync/heartbeat rev
                                  _ $ invalid-message $ str "|Expected numeric heartbeat revision: " edn
                              (= kind |sync/idle)
                                match (&list:nth items 1)
                                  (:number rev)
                                    Result :ok $ ClientMessage :sync/idle rev
                                  _ $ invalid-message $ str "|Expected numeric idle revision: " edn
                              (= kind |sync/resume)
                                match (&list:nth items 1)
                                  (:number rev)
                                    Result :ok $ ClientMessage :sync/resume rev
                                  _ $ invalid-message $ str "|Expected numeric resume revision: " edn
                              (= kind |sync/ack)
                                match (&list:nth items 1)
                                  (:number rev)
                                    Result :ok $ ClientMessage :sync/ack rev
                                  _ $ invalid-message $ str "|Expected numeric ack revision: " edn
                              (= kind |dispatch)
                                match
                                  decode-operation-edn $ &list:nth items 1
                                  (:ok op)
                                    Result :ok $ ClientMessage :dispatch op
                                  (:err err) (Result :err err)
                              true $ match (decode-operation-edn edn)
                                (:ok op)
                                  Result :ok $ ClientMessage :dispatch op
                                (:err err) (Result :err err)
                          _ $ invalid-message $ str "|Invalid client message head: " edn
                        match (decode-operation-edn edn)
                          (:ok op)
                            Result :ok $ ClientMessage :dispatch op
                          (:err err) (Result :err err)
                  _ $ invalid-message $ str "|Expected client message list: " edn
          :schema $ quote $ Fn String
            -> $ Result ClientMessage MessageDecodeError
        'read-path $ %{} 'CodeEntry
          :doc "|Legacy Map-only wire-path adapter. An empty path returns the value unchanged; missing keys and non-Map intermediates return nil, while false, zero, empty text and nil keys remain valid values/keys. Do not replace this with the throwing get-in walker or an eager concrete decoder. Callers decode at their actual typed consumer."
          :code $ quote $ defn read-path (base path)
            match (destruct-list path)
              (:none) (Some base)
              (:some field tail)
                match (try-decode-map-as base 'Map)
                  (:ok m)
                    match (get m field)
                      (:some value) (recur value tail)
                      (:none) None
                  (:err _) None
          :schema $ quote $ Fn Dynamic (List K)
            -> $ Option Dynamic
            :generics K
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |handles-non-map-boundaries)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert= (Some 1)
                      read-path
                        {} $ :a $ {} (:b 1)
                        [] :a :b
                    assert= None $ read-path
                      {} $ :a |not-a-map
                      [] :a :b
                    assert= (Some |leaf)
                      read-path |leaf $ []
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |mixed-keys-and-falsey-leaves)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert= (Some false)
                      read-path
                        {} $ :sessions $ {}
                          7 $ {} $ |visible false
                        [] :sessions 7 |visible
                    assert= (Some None)
                      read-path
                        {} $ :sessions $ {}
                          7 $ {} $ |visible None
                        [] :sessions 7 |visible
                    assert= None $ read-path ({}) ([] :missing)
                    assert= (Some false)
                      read-path false $ []
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |preserves-nil-key-and-nil-intermediate-contract)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  do
                    assert= (Some |nil-key)
                      read-path
                        {} $ :users $ {} (None |nil-key)
                        [] :users None
                    assert= None $ read-path
                      {} $ :users None
                      [] :users None
                    assert= (Some false)
                      read-path
                        {} $ :users $ {} (None false)
                        [] :users None
                    assert= (Some 0)
                      read-path
                        {} $ :users $ {} (None 0)
                        [] :users None
                    assert= (Some |)
                      read-path
                        {} $ :users $ {} (None |)
                        [] :users None
                  , &unit
              :tags $ #{} :option-wire-contract :server
        'route->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn route->twig-val (route)
            match route
              (:home)
                edn-diff/twig-fields $ [] $ edn-diff/twig-field :name (edn-diff/tag->twig-val :home)
              (:profile)
                edn-diff/twig-fields $ [] $ edn-diff/twig-field :name (edn-diff/tag->twig-val :profile)
              (:history hr)
                edn-diff/twig-fields $ []
                  edn-diff/twig-field :name $ edn-diff/tag->twig-val :history
                  edn-diff/twig-field :data $ .to-twig-val hr
              (:notes nr)
                edn-diff/twig-fields $ []
                  edn-diff/twig-field :name $ edn-diff/tag->twig-val :notes
                  edn-diff/twig-field :data $ .to-twig-val nr
          :schema $ quote $ Fn Route (-> edn-diff/TwigVal)
        'route-operation $ %{} 'CodeEntry
          :code $ quote $ defn route-operation (data)
            match (decode-route data)
              (:ok route) (Op :router/change route)
              (:err message)
                raise $ str |Invalid-route: message
          :schema $ quote $ Fn Route (-> Op)
        'route-to-map $ %{} 'CodeEntry
          :code $ quote $ defn route-to-map (route)
            let
                base $ assert-type ({}) (Map Tag DataValue)
              match route
                (:home) (assoc base :name :home)
                (:profile) (assoc base :name :profile)
                (:history data)
                  let
                      sub $ -> base
                        assoc :year $ :year data
                        assoc :week $ :week data
                        assoc :start $ :start data
                        assoc :end $ :end data
                    -> base (assoc :name :history) (assoc :data sub)
                (:notes data)
                  let
                      sub $ -> base
                        assoc :year $ :year data
                        assoc :month $ :month data
                    -> base (assoc :name :notes) (assoc :data sub)
          :schema $ quote $ Fn Route
            -> $ Map Tag DataValue
        'session $ %{} 'CodeEntry
          :code $ quote $ def session
            {} (:user-id None) (:id None) (:nickname None)
              :router $ {} (:name :home) (:data None) (:router None)
              :messages $ {}
          :schema $ quote $ Map Tag DataValue
        'session-record->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn session-record->twig-val (session)
            let
                init $ assert-type ([]) (List edn-diff/TwigEntry)
                msg-entries $ foldl
                  map-entries $ :messages session
                  , init $ fn (acc pair)
                    append acc $ edn-diff/twig-entry-str (:key pair)
                      .to-twig-val $ :value pair
                base $ []
                  edn-diff/twig-field :id $ edn-diff/num->twig-val $ :id session
                  edn-diff/twig-field :router $ .to-twig-val $ :router session
                  edn-diff/twig-field :messages $ edn-diff/TwigVal :map msg-entries
                with-uid $ append-opt-str-twig base :user-id $ :user-id session
              edn-diff/twig-fields $ append-opt-str-twig with-uid :nickname $ :nickname session
          :schema $ quote $ Fn SessionRecord (-> edn-diff/TwigVal)
        'session-to-map $ %{} 'CodeEntry
          :code $ quote $ defn session-to-map (session)
            let
                base $ assert-type ({}) (Map Tag DataValue)
                msgs $ filter-map-kv (:messages session)
                  fn (k v)
                    let
                        msg $ -> base
                          assoc :id $ :id v
                          assoc :text $ :text v
                      MapEntryDecision :keep k msg
                m $ -> base
                  assoc :id $ :id session
                  assoc :router $ route-to-map $ :router session
                  assoc :messages msgs
              -> m
                assoc-opt-str :user-id $ :user-id session
                assoc-opt-str :nickname $ :nickname session
          :schema $ quote $ Fn SessionRecord
            -> $ Map Tag DataValue
        'store->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn store->twig-val (store)
            Result :ok $ .to-twig-val $ ClientStoreView :fields store
          :schema $ quote $ Fn (Map Tag DataValue)
            -> $ Result edn-diff/TwigVal String
        'strip-none-data $ %{} 'CodeEntry
          :code $ quote $ defn strip-none-data (v)
            match v
              (Map m)
                filter-map-kv m $ fn (k val)
                  match val
                    (Option o)
                      match o
                        (:none) (MapEntryDecision :drop)
                        (:some inner)
                          MapEntryDecision :keep k $ strip-none-data inner
                    _ $ MapEntryDecision :keep k $ strip-none-data val
              (List xs) (map xs strip-none-data)
              _ v
          :schema $ quote $ Fn DataValue (-> DataValue)
        'task $ %{} 'CodeEntry
          :code $ quote $ def task
            {} (:id None) (:text |) (:detail |) (:pending? false) (:created-time None) (:touched-time None) (:finished-time None) (:archived-time None)
          :schema $ quote $ Map Tag DataValue
        'task-record->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn task-record->twig-val (task)
            let
                base $ []
                  edn-diff/twig-field :id $ edn-diff/str->twig-val $ :id task
                  edn-diff/twig-field :text $ edn-diff/str->twig-val $ :text task
                  edn-diff/twig-field :detail $ edn-diff/str->twig-val $ :detail task
                  edn-diff/twig-field :pending? $ edn-diff/bool->twig-val $ :pending? task
                with-ct $ append-opt-num-twig base :created-time $ :created-time task
                with-tt $ append-opt-num-twig with-ct :touched-time $ :touched-time task
                with-ft $ append-opt-num-twig with-tt :finished-time $ :finished-time task
              edn-diff/twig-fields $ append-opt-num-twig with-ft :archived-time $ :archived-time task
          :schema $ quote $ Fn TaskRecord (-> edn-diff/TwigVal)
        'task-to-map $ %{} 'CodeEntry
          :code $ quote $ defn task-to-map (task)
            let
                base $ assert-type ({}) (Map Tag DataValue)
                m $ -> base
                  assoc :id $ :id task
                  assoc :text $ :text task
                  assoc :detail $ :detail task
                  assoc :pending? $ :pending? task
              -> m
                assoc-opt-num :created-time $ :created-time task
                assoc-opt-num :touched-time $ :touched-time task
                assoc-opt-num :finished-time $ :finished-time task
                assoc-opt-num :archived-time $ :archived-time task
          :schema $ quote $ Fn TaskRecord
            -> $ Map Tag DataValue
        'test-database $ %{} 'CodeEntry
          :code $ quote $ defn test-database ()
            let
                tasks $ UserTasks :working
                  {}
                    |t1 $ TaskRecord :id |t1 :text |one :detail | :pending? false
                    |t2 $ TaskRecord :id |t2 :text |two :detail | :pending? true
                  , :pending ({}) :finished $ {}
                user-record $ UserRecord :id |u1 :name |Alice :nickname None :avatar None :password None :tasks tasks :notes $ {}
                session-record $ struct-with (new-session 7)
                  :user-id $ Some |u1
                  :messages $ {}
                    |m1 $ NotificationRecord :id |m1 :text |remove
                    |m2 $ NotificationRecord :id |m2 :text |keep
              DatabaseRecord :today |2026-09-26 :users
                {} $ |u1 user-record
                , :sessions $ {} (7 session-record)
                  8 $ new-session 8
          :schema $ quote $ Fn (-> DatabaseRecord)
        'try-data-value->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn try-data-value->twig-val (v)
            match v
              (Bool b)
                Result :ok $ edn-diff/bool->twig-val b
              (Number n)
                Result :ok $ edn-diff/num->twig-val n
              (String s)
                Result :ok $ edn-diff/str->twig-val s
              (Tag t)
                Result :ok $ edn-diff/tag->twig-val t
              (Option opt)
                match opt
                  (:none)
                    Result :ok $ edn-diff/TwigVal :nil
                  (:some inner) (try-data-value->twig-val inner)
              (List xs)
                let
                    init $ Result :ok $ assert-type ([]) (List edn-diff/TwigVal)
                    res $ foldl xs init $ fn (acc item)
                      match acc
                        (:err msg) (Result :err msg)
                        (:ok items)
                          match (try-data-value->twig-val item)
                            (:ok tv)
                              Result :ok $ append items tv
                            (:err msg) (Result :err msg)
                  match res
                    (:ok items)
                      Result :ok $ edn-diff/TwigVal :list items
                    (:err msg) (Result :err msg)
              (Map m)
                let
                    init $ Result :ok $ assert-type ([]) (List edn-diff/TwigEntry)
                    res $ foldl (map-entries m) init $ fn (acc pair)
                      match acc
                        (:err msg) (Result :err msg)
                        (:ok entries)
                          match
                            data-value->twig-key $ :key pair
                            (:err msg) (Result :err msg)
                            (:ok tk)
                              match
                                try-data-value->twig-val $ :value pair
                                (:err msg) (Result :err msg)
                                (:ok tv)
                                  Result :ok $ append entries $ edn-diff/TwigEntry :key tk :val tv
                  match res
                    (:ok entries)
                      Result :ok $ edn-diff/TwigVal :map entries
                    (:err msg) (Result :err msg)
          :schema $ quote $ Fn DataValue
            -> $ Result edn-diff/TwigVal String
        'twig-val->tag-map $ %{} 'CodeEntry
          :code $ quote $ defn twig-val->tag-map (v)
            edn->tag-map $ edn-diff/twig-val->edn v
          :schema $ quote $ Fn edn-diff/TwigVal
            -> $ Result (Map Tag DataValue) String
        'update-session $ %{} 'CodeEntry
          :code $ quote $ defn update-session (db sid f)
            match
              get (:sessions db) sid
              (:none) db
              (:some session-record)
                struct-with db $ :sessions $ assoc (:sessions db) sid (f session-record)
          :schema $ quote $ Fn DatabaseRecord Number
            Fn SessionRecord $ -> SessionRecord
            -> DatabaseRecord
        'update-user $ %{} 'CodeEntry
          :code $ quote $ defn update-user (db sid f)
            match
              get (:sessions db) sid
              (:none) db
              (:some session-record)
                match (:user-id session-record)
                  (:none) db
                  (:some uid)
                    match
                      get (:users db) uid
                      (:none) db
                      (:some user-record)
                        struct-with db $ :users $ assoc (:users db) uid (f user-record)
          :schema $ quote $ Fn DatabaseRecord Number
            Fn UserRecord $ -> UserRecord
            -> DatabaseRecord
        'user $ %{} 'CodeEntry
          :code $ quote $ def user
            {} (:name None) (:id None) (:nickname None) (:avatar None) (:password None)
              :tasks $ {}
                :working $ do task $ {}
                :pending $ {}
                :finished $ {}
              :notes $ do note $ {}
          :schema $ quote $ Map Tag DataValue
        'user-record->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn user-record->twig-val (u)
            let
                base $ []
                  edn-diff/twig-field :id $ edn-diff/str->twig-val $ :id u
                  edn-diff/twig-field :name $ edn-diff/str->twig-val $ :name u
                with-nn $ append-opt-str-twig base :nickname $ :nickname u
              edn-diff/twig-fields $ append-opt-str-twig with-nn :avatar $ :avatar u
          :schema $ quote $ Fn UserRecord (-> edn-diff/TwigVal)
        'user-to-map $ %{} 'CodeEntry
          :code $ quote $ defn user-to-map (user)
            let
                base $ assert-type ({}) (Map Tag DataValue)
                tasks $ :tasks user
                working $ filter-map-kv (:working tasks)
                  fn (k v)
                    MapEntryDecision :keep k $ task-to-map v
                pending $ filter-map-kv (:pending tasks)
                  fn (k v)
                    MapEntryDecision :keep k $ task-to-map v
                finished $ filter-map-kv (:finished tasks)
                  fn (k v)
                    MapEntryDecision :keep k $ task-to-map v
                tasks-map $ -> base (assoc :working working) (assoc :pending pending) (assoc :finished finished)
                notes $ filter-map-kv (:notes user)
                  fn (k v)
                    MapEntryDecision :keep k $ note-to-map v
                m $ -> base
                  assoc :id $ :id user
                  assoc :name $ :name user
                  assoc :notes notes
                  assoc :tasks tasks-map
              -> m
                assoc-opt-str :nickname $ :nickname user
                assoc-opt-str :avatar $ :avatar user
                assoc-opt-str :password $ :password user
          :schema $ quote $ Fn UserRecord
            -> $ Map Tag DataValue
        'validate-stored-users $ %{} 'CodeEntry
          :code $ quote $ defn validate-stored-users (users)
            let
                seed $ Result :ok users
              assert-type seed $ Result (Map String T) String
              foldl (-> users keys .to-list) seed $ fn (result user-id)
                match result
                  (:err message) (Result :err message)
                  (:ok _)
                    let
                        candidate $ .unwrap $ calcit.core/get users user-id
                      match (try-decode-map-as candidate 'Map)
                        (:ok candidate-map)
                          match (decode-user-record candidate-map)
                            (:ok user)
                              if
                                = user-id $ :id user
                                Result :ok users
                                Result :err $ str |storage.cirru/:users/ user-id "|:id differs from map key"
                            (:err detail)
                              Result :err $ str |storage.cirru/:users/ user-id |: detail
                        (:err _)
                          Result :err $ str |storage.cirru/:users/ user-id "|:legacy user record expected Map"
          :schema $ quote $ Fn (Map String T)
            -> $ Result (Map String T) String
            :generics T
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |accepts-legacy-user-map)
              :code $ quote $ assert= true
                match
                  validate-stored-users $ {} $ |u1
                    {} (:id |u1) (:name |Alice)
                      :tasks $ {}
                        :working $ {} $ |t1
                          {} (:id |t1) (:text |work) (:detail |) (:pending? false) (:created-time None)
                        :pending $ {}
                        :finished $ {}
                  (:ok users)
                    match
                      calcit.core/get
                        .unwrap $ calcit.core/get users |u1
                        , :name
                      (:some value) (&= |Alice value)
                      (:none) false
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-nested-user-error-with-key)
              :code $ quote $ assert= true
                match
                  validate-stored-users $ {} $ |u1
                    {} (:id |u1) (:name |Alice)
                      :tasks $ {}
                        :working $ {} $ |t1
                          {} (:id |t1) (:text 7) (:detail |) (:pending? false)
                        :pending $ {}
                        :finished $ {}
                  (:err message)
                    starts-with? message "|storage.cirru/:users/u1:decode-map-as failed at $.tasks.working.value.text:"
                  (:ok _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-typed-user-until-updaters-migrate)
              :code $ quote $ assert= true
                match
                  decode-user-record $ {} (:id |u1) (:name |Alice)
                  (:ok user)
                    match
                      validate-stored-users $ {} $ |u1 user
                      (:err message)
                        starts-with? message "|storage.cirru/:users/u1:legacy user record expected Map"
                      (:ok _) false
                  (:err _) false
              :tags $ #{} :server
            %{} 'TestEntry (:name |rejects-key-id-mismatch)
              :code $ quote $ assert= true
                match
                  validate-stored-users $ {} $ |u1
                    {} (:id |different) (:name |Alice)
                  (:err message) (starts-with? message "|storage.cirru/:users/u1:id differs from map key")
                  (:ok _) false
              :tags $ #{} :server
            %{} 'TestEntry
              :name |rejects-non-map-payloads-without-changing-empty-map
              :code $ quote $ do
                assert=
                  Result :err "|storage.cirru/:users/u1:legacy user record expected Map"
                  validate-stored-users $ {} $ |u1 None
                assert=
                  Result :err "|storage.cirru/:users/u1:legacy user record expected Map"
                  validate-stored-users $ {} $ |u1 false
                assert=
                  Result :err "|storage.cirru/:users/u1:legacy user record expected Map"
                  validate-stored-users $ {} $ |u1 0
                assert=
                  Result :err "|storage.cirru/:users/u1:legacy user record expected Map"
                  validate-stored-users $ {} $ |u1 |
                assert=
                  Result :ok $ {}
                  validate-stored-users $ {}
              :tags $ #{} :server
        'wire-pair-list $ %{} 'CodeEntry
          :code $ quote $ defn wire-pair-list (k v)
            let
                base $ assert-type ([]) (List DataValue)
              -> base (append k) (append v)
          :schema $ quote $ Fn Tag DataValue
            -> $ List DataValue
        'wire-tag-list $ %{} 'CodeEntry
          :code $ quote $ defn wire-tag-list (k)
            let
                base $ assert-type ([]) (List DataValue)
              append base k
          :schema $ quote $ Fn Tag
            -> $ List DataValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.schema $ :require (recollect.edn-diff :as edn-diff)
    'app.server $ %{} 'FileEntry
      :defs $ {}
        '*client-caches $ %{} 'CodeEntry
          :code $ quote $ defref *client-caches ({})
          :schema $ quote $ Ref
            Map Number $ Map Tag schema/DataValue
        '*client-states $ %{} 'CodeEntry
          :code $ quote $ defref *client-states ({})
          :schema $ quote $ Ref (Map Number ClientSyncState)
        '*dirty-clients $ %{} 'CodeEntry
          :code $ quote $ defref *dirty-clients (#{})
          :schema $ quote $ Ref (Set Number)
        '*initial-db $ %{} 'CodeEntry
          :code $ quote $ defref *initial-db
            if (path-exists? storage-file)
              let
                  raw-data $ read-file storage-file
                  loaded-db $ match (edn:parse raw-data)
                    (:ok parsed)
                      match
                        schema/load-database $ schema/edn->data-value parsed
                        (:ok db) db
                        (:err reason) (raise reason)
                    (:err reason) (raise reason)
                println |[storage] |loading storage-file |bytes $ count raw-data
                println |[storage] |loaded storage-file |users $ count $ :users loaded-db
                , loaded-db
              do (println |[storage] |missing storage-file) schema/empty-database
          :schema $ quote $ Ref schema/DatabaseRecord
        '*reader-reel $ %{} 'CodeEntry
          :code $ quote $ defref *reader-reel @*reel
          :schema $ quote $ Ref (ReelState schema/DatabaseRecord)
        '*reel $ %{} 'CodeEntry
          :code $ quote $ defref *reel
            ReelState :base @*initial-db :db @*initial-db :records ([]) :merged? false
          :schema $ quote $ Ref (ReelState schema/DatabaseRecord)
        '*sync-metrics $ %{} 'CodeEntry
          :code $ quote $ defref *sync-metrics
            SyncMetrics :last-diff-latency-ms 0 :last-patch-bytes 0 :pending-clients 0 :slow-clients 0 :resync-count 0 :patch-attempts 0 :snapshot-attempts 0 :last-revision 0
          :schema $ quote $ Ref SyncMetrics
        '*sync-retry-scheduled? $ %{} 'CodeEntry
          :code $ quote $ defref *sync-retry-scheduled? false
          :schema $ quote $ Ref Bool
        '*sync-revision $ %{} 'CodeEntry
          :code $ quote $ defref *sync-revision 0
          :schema $ quote $ Ref Number
        '*sync-scheduled? $ %{} 'CodeEntry
          :code $ quote $ defref *sync-scheduled? false
          :schema $ quote $ Ref Bool
        'ClientSyncState $ %{} 'CodeEntry
          :code $ quote $ defstruct ClientSyncState (:status Tag) (:last-heartbeat Number) (:acked-rev Number) (:dirty-rev Number) (:in-flight? Bool) (:needs-snapshot? Bool) (:slow-client? Bool)
            :sent-rev $ Option Number
            :sent-store $ Option $ Map Tag app.schema/DataValue
            :last-send-outcome $ Option Tag
          :schema $ quote StructDef
        'SyncMetrics $ %{} 'CodeEntry
          :doc "|Process-lifetime synchronization counters with read-time client gauges."
          :code $ quote $ defstruct SyncMetrics (:last-diff-latency-ms Number) (:last-patch-bytes Number) (:pending-clients Number) (:slow-clients Number) (:resync-count Number) (:patch-attempts Number) (:snapshot-attempts Number) (:last-revision Number)
          :schema $ quote StructDef
        'acknowledge-client! $ %{} 'CodeEntry
          :code $ quote $ defn acknowledge-client! (sid revision)
            let
                state $
                  get @*client-states sid
                  , .unwrap
              match (:sent-rev state)
                (:some sent-revision)
                  when (= revision sent-revision)
                    match (:sent-store state)
                      (:some sent-store)
                        do (swap! *client-caches assoc sid sent-store)
                          swap! *client-states update sid $ fn (current) (next-sync-ack-state current revision)
                          when
                            > (:dirty-rev state) revision
                            swap! *dirty-clients include sid
                            request-sync!
                      (:none) &unit
                (:none) &unit
            , &unit
          :schema $ quote $ Fn Number Number (-> Unit) (:features :io :state)
          :tests $ []
            %{} 'TestEntry (:name |ignores-negative-ack-without-pending-send)
              :code $ quote $ let
                  previous-states @*client-states
                  previous-caches @*client-caches
                reset! *client-states $ {} $ 1 empty-sync-state
                reset! *client-caches $ {}
                acknowledge-client! 1 -1
                let
                    observed-states @*client-states
                    observed-caches @*client-caches
                  reset! *client-states previous-states
                  reset! *client-caches previous-caches
                  assert=
                    {} $ 1 empty-sync-state
                    , observed-states
                  assert= ({}) observed-caches
              :tags $ #{} :server
            %{} 'TestEntry (:name |promotes-cache-only-after-matching-ack)
              :code $ quote $ let
                  previous-states @*client-states
                  previous-caches @*client-caches
                  old-store $ {} $ :value |old
                  new-store $ {} $ :value |new
                  pending $ next-sync-send-state
                    struct-with empty-sync-state (:status :active) (:dirty-rev 7)
                    , 7 new-store $ wss.core/WssSendOutcome :accepted
                reset! *client-states $ {} (1 pending) (2 empty-sync-state)
                reset! *client-caches $ {} $ 1 old-store
                acknowledge-client! 1 6
                let
                    stale-caches @*client-caches
                    stale-states @*client-states
                  acknowledge-client! 1 7
                  let
                      accepted-caches @*client-caches
                      accepted-states @*client-states
                    acknowledge-client! 1 7
                    let
                        duplicate-caches @*client-caches
                        duplicate-states @*client-states
                      reset! *client-states previous-states
                      reset! *client-caches previous-caches
                      assert=
                        {} $ 1 old-store
                        , stale-caches
                      assert= pending $
                        get stale-states 1
                        , .unwrap
                      assert=
                        {} $ 1 new-store
                        , accepted-caches
                      assert= (next-sync-ack-state pending 7)
                        (get accepted-states 1) .unwrap
                      assert= empty-sync-state $
                        get accepted-states 2
                        , .unwrap
                      assert= accepted-caches duplicate-caches
                      assert= accepted-states duplicate-states
              :tags $ #{} :server
        'current-date! $ %{} 'CodeEntry
          :code $ quote $ defn current-date! () (get-time!)
          :schema $ quote $ Fn (-> Date0) (:features :js-ffi)
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op sid)
            let
                op-id $ .to-string $ generate-id!
                op-time $ get-timestamp $ current-date!
                op-tag $ &enum:nth op 0
              println |[operation] |received op-tag |sid sid |id op-id
              match op
                (:effect/persist) (persist-db!)
                (:effect/ping) (wss-send! sid "|[] :effect/pong")
                _ $ let
                    previous-reel @*reel
                    next-reel $ reel-reducer previous-reel updater op sid op-id op-time config/dev?
                    changed? $ not= (:db previous-reel) (:db next-reel)
                  reset! *reel next-reel
                  println |[operation] |applied op-tag |sid sid |id op-id |changed changed?
                  request-sync!
            , &unit
          :schema $ quote $ Fn schema/Op Number (-> Unit) (:features :io :state)
          :tests $ [] $ %{} 'TestEntry (:name |ping-to-absent-peer-returns-unit)
            :code $ quote $ assert= &unit
              dispatch! (schema/Op :effect/ping) 2147483000
            :tags $ #{} :server
        'empty-sync-state $ %{} 'CodeEntry
          :code $ quote $ def empty-sync-state
            ClientSyncState :status :idle :last-heartbeat 0 :acked-rev 0 :dirty-rev 0 :in-flight? false :needs-snapshot? true :slow-client? false :sent-rev None :sent-store None :last-send-outcome None
          :schema $ quote ClientSyncState
        'get-backup-path! $ %{} 'CodeEntry
          :code $ quote $ defn get-backup-path! ()
            let
                now $ extract-time $ current-date!
              join-path $ [] calcit-dirname |backups
                match (calcit.core/get now :month)
                  (:some value) (str value)
                  (:none) |
                match (calcit.core/get now :day)
                  (:some value) (str value |-snapshot.cirru)
                  (:none) |-snapshot.cirru
          :schema $ quote $ Fn (-> String)
        'handle-client-message! $ %{} 'CodeEntry
          :code $ quote $ defn handle-client-message! (message sid)
            match message
              (:sync/active client-revision) (mark-client-active! sid client-revision false)
              (:sync/heartbeat client-revision)
                do (touch-client! sid client-revision) (wss-send! sid "|[] :effect/pong") &unit
              (:sync/idle client-revision) (mark-client-idle! sid client-revision)
              (:sync/resume client-revision)
                do (record-resync!) (mark-client-active! sid client-revision true)
              (:sync/ack revision) (acknowledge-client! sid revision)
              (:dispatch op) (dispatch! op sid)
          :schema $ quote $ Fn schema/ClientMessage Number (-> Unit) (:features :io :state)
        'handle-sync-send! $ %{} 'CodeEntry
          :code $ quote $ defn handle-sync-send! (sid revision new-store outcome) (swap! *client-states set-client-send-state sid revision new-store outcome)
            match outcome
              (:accepted) &unit
              (:backpressured)
                do (swap! *dirty-clients include sid) (request-sync-retry!)
              (:too-large) (println "|WebSocket sync payload is too large for client:" sid)
              (:closed) &unit
            , &unit
          :schema $ quote $ Fn Number Number (Map Tag schema/DataValue) WssSendOutcome (-> Unit) (:features :io :state)
          :tests $ [] $ %{} 'TestEntry (:name |all-outcomes-return-unit)
            :code $ quote $ let
                previous-states @*client-states
                previous-dirty @*dirty-clients
                previous-retry @*sync-retry-scheduled?
                store $ assert-type ({}) (Map Tag schema/DataValue)
              reset! *client-states $ {}
              reset! *dirty-clients $ #{}
              reset! *sync-retry-scheduled? true
              let
                  accepted $ handle-sync-send! 7 1 store $ WssSendOutcome :accepted
                  backpressured $ handle-sync-send! 7 1 store $ WssSendOutcome :backpressured
                  too-large $ handle-sync-send! 7 1 store $ WssSendOutcome :too-large
                  closed $ handle-sync-send! 7 1 store $ WssSendOutcome :closed
                  dirty @*dirty-clients
                reset! *client-states previous-states
                reset! *dirty-clients previous-dirty
                reset! *sync-retry-scheduled? previous-retry
                assert= &unit accepted
                assert= &unit backpressured
                assert= &unit too-large
                assert= &unit closed
                assert= (#{} 7) dirty
            :tags $ #{} :server
        'invalidate-sync-caches! $ %{} 'CodeEntry
          :code $ quote $ defn invalidate-sync-caches! ()
            reset! *client-caches $ {}
            each (keys @*client-states)
              fn (sid)
                swap! *client-states update sid $ fn (state)
                  struct-with
                    struct-with state (:needs-snapshot? true) (:in-flight? false)
                    :sent-rev None
                    :sent-store None
                let
                    state $
                      get @*client-states sid
                      , .unwrap
                  when
                    = :active $ :status state
                    swap! *dirty-clients include sid
          :schema $ quote $ Fn (-> Unit) (:features :state)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            println "|Running mode:" $ if config/dev? |dev |release
            let
                p? $ get-env |port
                port $ p? .fold
                  fn () 11009
                  fn (raw)
                    (parse-float raw) .unwrap-or 11009
              run-server! port
              println $ str "|Server started on port:" port
            ; "|init it before doing multi-threading"
            identity @*reader-reel
            on-control-c on-exit!
            set-interval! 600000 $ fn () $ persist-db!
            set-interval! 60000 $ fn () $ set-today!
          :schema $ quote $ Fn (-> FfiTask) (:features :io :state)
        'mark-client-active! $ %{} 'CodeEntry
          :code $ quote $ defn mark-client-active! (sid client-revision force-snapshot?)
            let
                state $
                  get @*client-states sid
                  , .unwrap-or $ struct-with empty-sync-state (:dirty-rev @*sync-revision)
                resumed? $ or force-snapshot? $ not= :active (:status state)
                next-state-base $ struct-with state (:status :active)
                  :last-heartbeat $ now-ms
                  :acked-rev $ if resumed? client-revision $ :acked-rev state
                  :in-flight? $ if resumed? false $ :in-flight? state
                  :needs-snapshot? $ or resumed? $ :needs-snapshot? state
                next-state $ if resumed?
                  struct-with next-state-base (:sent-rev None) (:sent-store None)
                  , next-state-base
              swap! *client-states assoc sid next-state
              when resumed? (swap! *client-caches dissoc sid) (swap! *dirty-clients include sid) (request-sync!)
            , &unit
          :schema $ quote $ Fn Number Number Bool (-> Unit) (:features :io :state)
        'mark-client-idle! $ %{} 'CodeEntry
          :code $ quote $ defn mark-client-idle! (sid client-revision)
            when
              .some? $ get @*client-states sid
              swap! *client-states update sid $ fn (state)
                struct-with
                  struct-with state (:status :idle) (:acked-rev client-revision) (:in-flight? false) (:needs-snapshot? true)
                  :sent-rev None
                  :sent-store None
              swap! *client-caches dissoc sid
              swap! *dirty-clients exclude sid
            , &unit
          :schema $ quote $ Fn Number Number (-> Unit) (:features :state)
        'mark-clients-dirty! $ %{} 'CodeEntry
          :code $ quote $ defn mark-clients-dirty! (revision)
            each (keys @*client-states)
              fn (sid)
                let
                    state $
                      get @*client-states sid
                      , .unwrap
                  swap! *client-states set-client-dirty-revision sid revision
                  when
                    = :active $ :status state
                    swap! *dirty-clients include sid
          :schema $ quote $ Fn Number (-> Unit) (:features :state)
        'next-sync-ack-state $ %{} 'CodeEntry
          :code $ quote $ defn next-sync-ack-state (current revision)
            struct-with
              struct-with current (:acked-rev revision) (:in-flight? false)
              :sent-rev None
              :sent-store None
          :schema $ quote $ Fn ClientSyncState Number (-> ClientSyncState)
          :tests $ [] $ %{} 'TestEntry
            :name |repeated-backpressure-converges-to-latest-revision
            :code $ quote $ let
                initial $ struct-with empty-sync-state (:status :active) (:acked-rev 3) (:dirty-rev 4) (:in-flight? false) (:needs-snapshot? false)
                after-first-backpressure $ next-sync-send-state initial 4
                  {} $ :value 4
                  wss.core/WssSendOutcome :backpressured
                after-latest-backpressure $ next-sync-send-state
                  struct-with after-first-backpressure $ :dirty-rev 7
                  , 7
                    {} $ :value 7
                    wss.core/WssSendOutcome :backpressured
                accepted-latest $ next-sync-send-state
                  struct-with after-latest-backpressure $ :dirty-rev 9
                  , 9
                    {} $ :value 9
                    wss.core/WssSendOutcome :accepted
              assert=
                struct-with empty-sync-state (:status :active) (:acked-rev 9) (:dirty-rev 9) (:in-flight? false) (:needs-snapshot? false) (:slow-client? false)
                  :last-send-outcome $ Some :accepted
                next-sync-ack-state accepted-latest 9
            :tags $ #{} :server
        'next-sync-metrics $ %{} 'CodeEntry
          :code $ quote $ defn next-sync-metrics (metrics message-kind revision diff-latency payload)
            struct-with metrics (:last-diff-latency-ms diff-latency)
              :last-patch-bytes $ if (= message-kind :patch) payload.utf8-byte-count $ :last-patch-bytes metrics
              :patch-attempts $ if (= message-kind :patch)
                inc $ :patch-attempts metrics
                :patch-attempts metrics
              :snapshot-attempts $ if (= message-kind :snapshot)
                inc $ :snapshot-attempts metrics
                :snapshot-attempts metrics
              :last-revision revision
          :schema $ quote $ Fn SyncMetrics Tag Number Number String (-> SyncMetrics)
          :tests $ [] $ %{} 'TestEntry (:name |advances-patch-and-snapshot-counters)
            :code $ quote $ let
                initial $ SyncMetrics :last-diff-latency-ms 0 :last-patch-bytes 0 :pending-clients 0 :slow-clients 0 :resync-count 0 :patch-attempts 0 :snapshot-attempts 0 :last-revision 0
                after-patch $ next-sync-metrics initial :patch 7 3 "|A😀"
              assert=
                SyncMetrics :last-diff-latency-ms 2 :last-patch-bytes 5 :pending-clients 0 :slow-clients 0 :resync-count 0 :patch-attempts 1 :snapshot-attempts 1 :last-revision 8
                next-sync-metrics after-patch :snapshot 8 2 |ignored
            :tags $ #{} :server
        'next-sync-send-state $ %{} 'CodeEntry
          :doc "|Advance one client synchronization state from a typed transport admission outcome."
          :code $ quote $ defn next-sync-send-state (current revision new-store outcome)
            match outcome
              (:accepted)
                struct-with current
                  :sent-rev $ Some revision
                  :sent-store $ Some new-store
                  :in-flight? true
                  :needs-snapshot? false
                  :slow-client? false
                  :last-send-outcome $ Some :accepted
              (:backpressured)
                struct-with current
                  :dirty-rev $ let
                      current-dirty $ :dirty-rev current
                    if (> revision current-dirty) revision current-dirty
                  :slow-client? true
                  :last-send-outcome $ Some :backpressured
              (:too-large)
                struct-with current (:needs-snapshot? true) (:slow-client? true)
                  :last-send-outcome $ Some :too-large
              (:closed)
                struct-with
                  struct-with current (:status :idle) (:in-flight? false)
                    :last-send-outcome $ Some :closed
                  :sent-rev None
                  :sent-store None
          :schema $ quote $ Fn ClientSyncState Number (Map Tag schema/DataValue) WssSendOutcome (-> ClientSyncState)
          :tests $ []
            %{} 'TestEntry (:name |accepted-records-pending-store)
              :code $ quote $ assert=
                struct-with empty-sync-state (:status :active)
                  :sent-rev $ Some 7
                  :sent-store $ Some $ {} (:value 1)
                  :in-flight? true
                  :needs-snapshot? false
                  :slow-client? false
                  :last-send-outcome $ Some :accepted
                next-sync-send-state
                  struct-with empty-sync-state $ :status :active
                  , 7
                    {} $ :value 1
                    wss.core/WssSendOutcome :accepted
              :tags $ #{} :server
            %{} 'TestEntry (:name |oversized-payload-requires-snapshot)
              :code $ quote $ assert=
                struct-with empty-sync-state (:status :active) (:needs-snapshot? true) (:slow-client? true)
                  :last-send-outcome $ Some :too-large
                next-sync-send-state
                  struct-with empty-sync-state $ :status :active
                  , 7
                    {} $ :value 1
                    wss.core/WssSendOutcome :too-large
              :tags $ #{} :server
            %{} 'TestEntry (:name |closed-clears-pending-send)
              :code $ quote $ assert=
                struct-with empty-sync-state (:status :idle) (:in-flight? false)
                  :last-send-outcome $ Some :closed
                next-sync-send-state
                  struct-with empty-sync-state (:status :active) (:in-flight? true)
                    :sent-rev $ Some 7
                    :sent-store $ Some $ {} (:value 1)
                  , 7
                    {} $ :value 1
                    wss.core/WssSendOutcome :closed
              :tags $ #{} :server
            %{} 'TestEntry (:name |backpressure-preserves-latest-dirty-revision)
              :code $ quote $ assert=
                struct-with empty-sync-state (:status :active) (:acked-rev 5) (:dirty-rev 7) (:slow-client? true)
                  :last-send-outcome $ Some :backpressured
                next-sync-send-state
                  struct-with empty-sync-state (:status :active) (:acked-rev 5) (:dirty-rev 6)
                  , 7
                    {} $ :value 1
                    wss.core/WssSendOutcome :backpressured
              :tags $ #{} :server
        'now-ms $ %{} 'CodeEntry
          :code $ quote $ defn now-ms ()
            get-timestamp $ current-date!
          :schema $ quote $ Fn (-> Number)
        'on-exit! $ %{} 'CodeEntry
          :code $ quote $ defn on-exit! () (persist-db!) (; println "|exit code is...") (quit! 0)
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'patch-operation-limit $ %{} 'CodeEntry
          :code $ quote $ def patch-operation-limit 64
          :schema $ quote Number
        'persist-db! $ %{} 'CodeEntry
          :code $ quote $ defn persist-db! ()
            let
                db $ assert-type (:db @*reel) schema/DatabaseRecord
                file-content $ format-cirru-edn $ schema/database-to-map
                  struct-with db $ :sessions $ {}
                storage-path storage-file
                backup-path $ get-backup-path!
              println |[storage] |persisting storage-path |backup backup-path |bytes $ count file-content
              check-write-file! storage-path file-content
              check-write-file! backup-path file-content
              println |[storage] |persisted storage-path |backup backup-path
              , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'read-sync-metrics $ %{} 'CodeEntry
          :doc "|Read synchronization counters plus current pending and slow-client gauges."
          :code $ quote $ defn read-sync-metrics ()
            let
                states @*client-states
                pending-clients $ .len $ .filter-kv states
                  fn (sid state) (:in-flight? state)
                slow-clients $ .len $ .filter-kv states
                  fn (sid state) (:slow-client? state)
              struct-with @*sync-metrics (:pending-clients pending-clients) (:slow-clients slow-clients)
          :schema $ quote $ Fn (-> SyncMetrics) (:features :state)
          :tests $ []
            %{} 'TestEntry (:name |typed-metrics-gauges)
              :code $ quote $ let
                  metrics $ read-sync-metrics
                assert= 0 $ :pending-clients metrics
                assert= 0 $ :slow-clients metrics
              :tags $ #{} :server
            %{} 'TestEntry (:name |counts-clients-with-identical-state)
              :code $ quote $ let
                  previous @*client-states
                  pending $ struct-with empty-sync-state (:in-flight? true) (:slow-client? true)
                reset! *client-states $ {} (1 pending) (2 pending) (3 empty-sync-state)
                let
                    observed $ read-sync-metrics
                  reset! *client-states previous
                  assert= 2 $ :pending-clients observed
                  assert= 2 $ :slow-clients observed
              :tags $ #{} :server
        'record-resync! $ %{} 'CodeEntry
          :code $ quote $ defn record-resync! ()
            swap! *sync-metrics $ fn (metrics)
              struct-with metrics $ :resync-count $ inc (:resync-count metrics)
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :state)
          :tests $ [] $ %{} 'TestEntry (:name |increments-only-resync-counter)
            :code $ quote $ let
                previous @*sync-metrics
                first-result $ record-resync!
                second-result $ record-resync!
                observed @*sync-metrics
              reset! *sync-metrics previous
              assert= &unit first-result
              assert= &unit second-result
              assert=
                struct-with previous $ :resync-count $ + 2 (:resync-count previous)
                , observed
            :tags $ #{} :server
        'record-sync-send! $ %{} 'CodeEntry
          :code $ quote $ defn record-sync-send! (message-kind revision diff-latency payload) (swap! *sync-metrics next-sync-metrics message-kind revision diff-latency payload) &unit
          :schema $ quote $ Fn Tag Number Number String (-> Unit) (:features :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! () (println "|Code updated..")
            if (not config/dev?) (raise "|reloading only happens in dev mode")
            reset! *reel $ refresh-reel @*reel @*initial-db replay-updater
            invalidate-sync-caches!
            request-sync!
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'render-loop! $ %{} 'CodeEntry
          :code $ quote $ defn render-loop! ()
            when
              not $ identical? @*reader-reel @*reel
              reset! *reader-reel @*reel
              swap! *sync-revision inc
              mark-clients-dirty! @*sync-revision
            sync-clients! @*reader-reel
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'request-sync! $ %{} 'CodeEntry
          :code $ quote $ defn request-sync! ()
            if @*sync-scheduled? &unit $ do (reset! *sync-scheduled? true)
              set-timeout! sync-coalesce-delay $ fn () (reset! *sync-scheduled? false) (render-loop!)
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
          :tests $ [] $ %{} 'TestEntry (:name |already-scheduled-returns-unit)
            :code $ quote $ let
                previous @*sync-scheduled?
              reset! *sync-scheduled? true
              let
                  result $ request-sync!
                  scheduled? @*sync-scheduled?
                reset! *sync-scheduled? previous
                assert= &unit result
                assert= true scheduled?
            :tags $ #{} :server
        'request-sync-retry! $ %{} 'CodeEntry
          :code $ quote $ defn request-sync-retry! ()
            if @*sync-retry-scheduled? &unit $ do (reset! *sync-retry-scheduled? true)
              set-timeout! sync-retry-delay $ fn () (reset! *sync-retry-scheduled? false)
                when
                  not $ empty? @*dirty-clients
                  request-sync!
                , &unit
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
          :tests $ [] $ %{} 'TestEntry (:name |already-scheduled-returns-unit)
            :code $ quote $ let
                previous @*sync-retry-scheduled?
              reset! *sync-retry-scheduled? true
              let
                  result $ request-sync-retry!
                  scheduled? @*sync-retry-scheduled?
                reset! *sync-retry-scheduled? previous
                assert= &unit result
                assert= true scheduled?
            :tags $ #{} :server
        'run-server! $ %{} 'CodeEntry
          :code $ quote $ defn run-server! (port)
            wss-serve!
              {} $ :port port
              fn (data)
                match data
                  (:connect sid)
                    do
                      swap! *client-states assoc sid $ struct-with empty-sync-state (:status :idle)
                        :last-heartbeat $ now-ms
                        :acked-rev 0
                        :dirty-rev @*sync-revision
                        :in-flight? false
                        :needs-snapshot? true
                      dispatch! (schema/Op :session/connect) sid
                      println "|New client."
                  (:message sid msg)
                    match (schema/parse-client-message msg)
                      (:ok message) (handle-client-message! message sid)
                      (:err error) (eprintln "|Invalid client message:" sid error)
                  (:disconnect sid)
                    do (println "|Client closed!")
                      dispatch! (schema/Op :session/disconnect) sid
                      swap! *client-caches dissoc sid
                      swap! *client-states dissoc sid
                      swap! *dirty-clients exclude sid
                  _ $ println "|unknown data:" data
                , &unit
              Some $ .unwrap-or (get-env |WSS_BIND_ADDRESS) |0.0.0.0
            , &unit
          :schema $ quote $ Fn Number (-> Unit) (:features :io :state)
        'set-client-dirty-revision $ %{} 'CodeEntry
          :code $ quote $ defn set-client-dirty-revision (states sid revision)
            let
                state $
                  get states sid
                  , .unwrap
              assoc states sid $ struct-with state $ :dirty-rev revision
          :schema $ quote $ Fn (Map Number ClientSyncState) Number Number
            -> $ Map Number ClientSyncState
          :tests $ [] $ %{} 'TestEntry (:name |preserves-other-client-state)
            :code $ quote $ let
                states $ {}
                  1 $ struct-with empty-sync-state (:status :active) (:dirty-rev 2)
                  2 $ struct-with empty-sync-state (:status :idle) (:dirty-rev 3)
                next $ set-client-dirty-revision states 1 7
              assert= 7 $ :dirty-rev $ .unwrap (calcit.core/get next 1)
              assert= :active $ :status $ .unwrap (calcit.core/get next 1)
              assert=
                .unwrap $ calcit.core/get states 2
                .unwrap $ calcit.core/get next 2
              assert= 2 $ :dirty-rev $ .unwrap (calcit.core/get states 1)
            :tags $ #{} :server
        'set-client-last-heartbeat $ %{} 'CodeEntry
          :code $ quote $ defn set-client-last-heartbeat (states sid timestamp)
            let
                state $
                  get states sid
                  , .unwrap
              assoc states sid $ struct-with state $ :last-heartbeat timestamp
          :schema $ quote $ Fn (Map Number ClientSyncState) Number Number
            -> $ Map Number ClientSyncState
          :tests $ [] $ %{} 'TestEntry (:name |preserves-other-client-state)
            :code $ quote $ let
                states $ {}
                  1 $ struct-with empty-sync-state (:status :active) (:last-heartbeat 2)
                  2 $ struct-with empty-sync-state (:status :idle) (:last-heartbeat 3)
                next $ set-client-last-heartbeat states 1 7
              assert= 7 $ :last-heartbeat $ .unwrap (calcit.core/get next 1)
              assert= :active $ :status $ .unwrap (calcit.core/get next 1)
              assert=
                .unwrap $ calcit.core/get states 2
                .unwrap $ calcit.core/get next 2
            :tags $ #{} :server
        'set-client-send-state $ %{} 'CodeEntry
          :code $ quote $ defn set-client-send-state (states sid revision new-store outcome)
            match (get states sid)
              (:some current)
                assoc states sid $ next-sync-send-state current revision new-store outcome
              (:none) states
          :schema $ quote $ Fn (Map Number ClientSyncState) Number Number (Map Tag schema/DataValue) WssSendOutcome
            -> $ Map Number ClientSyncState
          :tests $ []
            %{} 'TestEntry (:name |accepted-update-preserves-other-client)
              :code $ quote $ let
                  states $ {}
                    1 $ struct-with empty-sync-state $ :status :active
                    2 $ struct-with empty-sync-state $ :status :idle
                  next $ set-client-send-state states 1 7
                    {} $ :value 1
                    wss.core/WssSendOutcome :accepted
                assert= 7 $ .unwrap $ :sent-rev
                  .unwrap $ calcit.core/get next 1
                assert= true $ :in-flight? $ .unwrap (calcit.core/get next 1)
                assert=
                  .unwrap $ calcit.core/get states 2
                  .unwrap $ calcit.core/get next 2
                assert= false $ .some? $ :sent-rev
                  .unwrap $ calcit.core/get states 1
              :tags $ #{} :server
            %{} 'TestEntry (:name |missing-client-is-unchanged)
              :code $ quote $ let
                  states $ {} $ 1
                    struct-with empty-sync-state $ :status :active
                  next $ set-client-send-state states 3 7
                    {} $ :value 1
                    wss.core/WssSendOutcome :accepted
                assert= states next
              :tags $ #{} :server
        'set-today! $ %{} 'CodeEntry
          :code $ quote $ defn set-today! ()
            let
                today $ format-time (current-date!) (Some |%Y-%m-%d)
                reel @*reel
                old-today $ :today $ assert-type (:db reel) schema/DatabaseRecord
              when (not= today old-today)
                dispatch! (schema/Op :today today) 0
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :state)
        'storage-file $ %{} 'CodeEntry
          :code $ quote $ def storage-file
            if (empty? calcit-dirname) (:storage-file config/site)
              join-path $ [] calcit-dirname $ :storage-file config/site
          :schema $ quote String
        'sync-client! $ %{} 'CodeEntry
          :code $ quote $ defn sync-client! (sid reel revision) (swap! *dirty-clients exclude sid)
            let
                state $
                  get @*client-states sid
                  , .unwrap
              when
                and
                  = :active $ :status state
                  not $ :in-flight? state
                let
                    db $ schema/database-to-map $ :db reel
                    records $ :records reel
                    session $ .unwrap-or
                      schema/read-path db $ [] :sessions sid
                      , schema/session
                    old-store-option $ get @*client-caches sid
                    new-store $ twig-container db session records
                    next-twig $ match (schema/store->twig-val new-store)
                      (:ok tv) tv
                      (:err reason) (raise reason)
                    next-store $ match (schema/twig-val->tag-map next-twig)
                      (:ok m) m
                      (:err reason) (raise reason)
                    needs-snapshot? $ or (:needs-snapshot? state) (.none? old-store-option)
                    diff-start $ now-ms
                    changes $ if needs-snapshot? ([])
                      let
                          old-twig $ match
                            schema/store->twig-val $ .unwrap old-store-option
                            (:ok tv) tv
                            (:err reason) (raise reason)
                        edn-diff/diff-twig-val old-twig next-twig
                    diff-latency $ - (now-ms) diff-start
                    send-snapshot? $ or needs-snapshot? $ > (count changes) patch-operation-limit
                    base-revision $ :acked-rev state
                  if send-snapshot?
                    let
                        payload $ schema/format-server-snapshot revision next-twig
                      record-sync-send! :snapshot revision diff-latency payload
                      handle-sync-send! sid revision next-store $ wss-send! sid payload
                    if
                      not= changes $ []
                      let
                          payload $ schema/format-server-patch base-revision revision changes
                        record-sync-send! :patch revision diff-latency payload
                        handle-sync-send! sid revision next-store $ wss-send! sid payload
                      , &unit
            , &unit
          :schema $ quote $ Fn Number (ReelState schema/DatabaseRecord) Number (-> Unit) (:features :io :state) (:open :decode)
        'sync-clients! $ %{} 'CodeEntry
          :code $ quote $ defn sync-clients! (reel)
            when
              not $ empty? @*dirty-clients
              let
                  revision @*sync-revision
                  clients @*dirty-clients
                each clients $ fn (sid)
                  when
                    .some? $ get @*client-states sid
                    sync-client! sid reel revision
            , &unit
          :schema $ quote $ Fn (ReelState schema/DatabaseRecord) (-> Unit) (:features :io :state)
        'sync-coalesce-delay $ %{} 'CodeEntry
          :code $ quote $ def sync-coalesce-delay 16
          :schema $ quote Number
        'sync-retry-delay $ %{} 'CodeEntry
          :code $ quote $ def sync-retry-delay 200
          :schema $ quote Number
        'touch-client! $ %{} 'CodeEntry
          :code $ quote $ defn touch-client! (sid client-revision)
            let
                state $
                  get @*client-states sid
                  , .unwrap
              if
                = :active $ :status state
                swap! *client-states set-client-last-heartbeat sid $ now-ms
                mark-client-active! sid client-revision true
            , &unit
          :schema $ quote $ Fn Number Number (-> Unit) (:features :io :state)
          :tests $ [] $ %{} 'TestEntry
            :name |active-heartbeat-returns-unit-and-preserves-peers
            :code $ quote $ let
                previous @*client-states
                active $ struct-with empty-sync-state (:status :active) (:last-heartbeat 0)
                other $ struct-with empty-sync-state $ :last-heartbeat 42
              reset! *client-states $ {} (7 active) (8 other)
              let
                  result $ touch-client! 7 0
                  updated @*client-states
                reset! *client-states previous
                assert= &unit result
                assert= other $ .unwrap $ calcit.core/get updated 8
                assert= :active $ :status $ .unwrap (calcit.core/get updated 7)
                assert |heartbeat-advanced $ >
                  :last-heartbeat $ .unwrap $ calcit.core/get updated 7
                  , 0
            :tags $ #{} :server
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.server $ :require (app.schema :as schema)
          app.updater :refer $ updater replay-updater
          cumulo-reel.core :refer $ reel-reducer refresh-reel ReelState
          app.config :as config
          app.twig.container :refer $ twig-container
          wss.core :refer $ WssSendOutcome wss-serve! wss-send!
          app.$meta :refer $ calcit-dirname
          calcit.std.fs :refer $ path-exists? check-write-file!
          calcit.std.time :refer $ set-interval! set-timeout!
          calcit.std.path :refer $ join-path
          calcit.std.date :refer $ extract-time Date0 format-time get-timestamp get-time!
          recollect.edn-diff :as edn-diff
    'app.style $ %{} 'FileEntry
      :defs $ {}
        'button $ %{} 'CodeEntry
          :code $ quote $ def button
            merge ui/button $ {} $ :background-color :white
          :schema $ quote $ Map Tag respo-ui.schema/StyleValue
        'link $ %{} 'CodeEntry
          :code $ quote $ def link
            {} (:text-decoration :underline) (:cursor :pointer)
              :color $ hsl 240 80 80
              :font-family ui/font-fancy
          :schema $ quote $ Map Tag respo.schema/CssValue
        'merge-style-pair $ %{} 'CodeEntry
          :code $ quote $ defn merge-style-pair (a b) (&merge a b)
          :schema $ quote $ Fn (Map Tag respo-ui.schema/StyleValue) (Map Tag respo-ui.schema/StyleValue)
            -> $ Map Tag respo-ui.schema/StyleValue
        'merge-styles $ %{} 'CodeEntry
          :doc "|Combines heterogeneous Respo style maps at the rendering boundary."
          :code $ quote $ defmacro merge-styles (x0 & xs)
            if (empty? xs) x0 $ quasiquote $ app.style/merge-style-pair ~x0 (app.style/merge-styles ~@xs)
          :schema $ quote $ Macro
            Expr $ Map Tag respo-ui.schema/StyleValue
            & $ Expr $ Map Tag respo-ui.schema/StyleValue
            -> $ Expr $ Map Tag respo-ui.schema/StyleValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.style $ :require
          respo-ui.core :refer $ hsl
          respo-ui.core :as ui
    'app.twig.container $ %{} 'FileEntry
      :defs $ {}
        'parse-date $ %{} 'CodeEntry
          :code $ quote $ defn parse-date (time format) (parse-time time format)
          :schema $ quote $ Fn String String (-> Date0) (:features :js-ffi)
          :tests $ [] $ %{} 'TestEntry (:expect-trap "|parse-time failed") (:name |parses-offset-and-rejects-invalid-input)
            :code $ quote $ do
              assert= 1417176009000 $ get-timestamp $ parse-date "|2014-11-28 21:00:09 +09:00" "|%Y-%m-%d %H:%M:%S %z"
              parse-date |invalid "|%Y-%m-%d %H:%M:%S %z"
              , &unit
            :tags $ #{} :server
        'twig-container $ %{} 'CodeEntry
          :doc "|Project the existing client wire Map. Retain the router Option until its consumer: logged-out wire fields preserve opaque values and explicit nil, while logged-in routing decodes Map after the user boundary. The legacy today/week fields and nil-capable user-key path remain wire/path adapters, not typed business defaults; client consumers validate them separately."
          :code $ quote $ defn twig-container (db session records)
            let
                session-data $ match (try-decode-map-as session 'Map)
                  (:ok m)
                    decode-map-as m $ Map Tag Dynamic
                  (:err _)
                    decode-map-as schema/session $ Map Tag Dynamic
                user-id $ calcit.core/get session-data :user-id
                logged-in? $ match user-id
                  (:some value)
                    match
                      try-decode-map-as value $ Option String
                      (:ok opt) (.some? opt)
                      (:err _)
                        not $ &= value None
                  (:none) false
                router-option $ calcit.core/get session-data :router
                base-data $ schema/assoc-legacy-optional
                  {} (:logged-in? logged-in?) (:session session-data)
                    :reel-length $ .len records
                  , :router router-option
                merged $ merge base-data $ decode-map-as
                  if logged-in?
                    let
                        user $ match
                          schema/read-path db $ [] :users $ .unwrap user-id
                          (:some value)
                            decode-map-as value $ Map Tag Dynamic
                          (:none)
                            decode-map-as None $ Map Tag Dynamic
                        router $ match router-option
                          (:some value) (decode-map-as value 'Map)
                          (:none) (decode-map-as None 'Map)
                      schema/assoc-legacy-optional
                        {}
                          :user $ twig-user user
                          :router $ assoc router :data $ match (calcit.core/get router :name)
                            (:some selected-route-name)
                              match selected-route-name
                                :home $ schema/assoc-legacy-optional ({}) :tasks $ schema/read-path user ([] :tasks :working)
                                :history $ schema/assoc-legacy-optional
                                  {} $ :tasks $ twig-tasks-by-week
                                    match (calcit.core/get router :data)
                                      (:some value) (decode-map-as value 'app.schema/HistoryRoute)
                                      (:none) (decode-map-as None 'app.schema/HistoryRoute)
                                    match
                                      schema/read-path user $ [] :tasks :finished
                                      (:some value)
                                        decode-map-as value $ Map String $ Map Tag Dynamic
                                      (:none)
                                        decode-map-as None $ Map String $ Map Tag Dynamic
                                  , :week $ calcit.core/get router :data
                                :notes $ twig-notes-by-month
                                  match (calcit.core/get router :data)
                                    (:some value) (decode-map-as value 'app.schema/NotesRoute)
                                    (:none) (decode-map-as None 'app.schema/NotesRoute)
                                  decode-map-as
                                    match (calcit.core/get user :notes)
                                      (:some notes-value)
                                        match (try-decode-map-as notes-value 'Map)
                                          (:ok notes-map) notes-map
                                          (:err _) ({})
                                      (:none) ({})
                                    Map String $ Map Tag Dynamic
                                :profile $ twig-members
                                  match (calcit.core/get db :sessions)
                                    (:some value)
                                      decode-map-as value $ Map Dynamic $ Map Tag Dynamic
                                    (:none)
                                      decode-map-as None $ Map Dynamic $ Map Tag Dynamic
                                  match (calcit.core/get db :users)
                                    (:some value)
                                      decode-map-as value $ Map String $ Map Tag Dynamic
                                    (:none)
                                      decode-map-as None $ Map String $ Map Tag Dynamic
                                _ $ {}
                            (:none) ({})
                          :count $ count $ match (calcit.core/get db :sessions)
                            (:some value) (decode-map-as value 'Map)
                            (:none) (decode-map-as None 'Map)
                          :color $ rand-hex-color!
                        , :today $ get db :today
                    {}
                  Map Tag Dynamic
              decode-map-as merged $ Map Tag schema/DataValue
          :schema $ quote $ Fn (Map Tag D) S (List R)
            -> $ Map Tag schema/DataValue
            :generics D S R
            :features :io
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |defaults-missing-session)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      init-db $ decode-map-as ({}) (Map Tag Dynamic)
                      init-records $ []
                      result $ twig-container init-db None init-records
                    assert= true $ map? result
                    assert= schema/session $ match (calcit.core/get result :session)
                      (:some value) value
                      (:none) None
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |omits-private-fields-for-logged-in-user)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      user $ -> schema/user (assoc :id |u) (assoc :name |Alice) (assoc :password |secret)
                      db $ assoc
                        decode-map-as schema/database $ Map Tag Dynamic
                        , :users $ {} (|u user)
                      session $ assoc schema/session :user-id |u
                      twig $ twig-container db session $ []
                      visible-user $ decode-map-as
                        .unwrap $ calcit.core/get twig :user
                        Map Tag schema/DataValue
                    assert= (Some |Alice) (calcit.core/get visible-user :name)
                    assert= false $ contains? visible-user :password
                    assert= false $ contains? visible-user :tasks
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |legacy-user-without-notes-opens-notes)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      db $ assoc
                        decode-map-as schema/database $ Map Tag Dynamic
                        , :users $ {}
                          |u1 $ {} (:id |u1) (:name |Alice)
                      session0 $ decode-map-as (assoc schema/session :user-id |u1) (Map Tag Dynamic)
                      session $ assoc session0 :router $ {} (:name :notes)
                        :data $ {} (:year 2026) (:month 8)
                      twig $ twig-container db session $ []
                      notes $ .unwrap $ schema/read-path twig ([] :router :data)
                    assert |legacy-notes-stays-map $ map? notes
                    assert |legacy-notes-is-empty $ empty? notes
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |preserves-unknown-route-and-extra-fields)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      user $ assoc schema/user :id |u1
                      db $ assoc
                        decode-map-as schema/database $ Map Tag Dynamic
                        , :users $ {} (|u1 user)
                      route $ {} (:name :future-route) (:data |old-data) (|extension 42)
                      session $ assoc
                        decode-map-as (assoc schema/session :user-id |u1) (Map Tag Dynamic)
                        , :router route
                      twig $ twig-container db session $ []
                    assert=
                      assoc route :data $ {}
                      match (calcit.core/get twig :router)
                        (:some value) value
                        (:none) None
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |logged-out-router-is-not-consumed)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      session $ assoc schema/session :router |opaque-router
                      twig $ twig-container
                        decode-map-as schema/database $ Map Tag Dynamic
                        , session $ []
                    assert= |opaque-router $ match (calcit.core/get twig :router)
                      (:some value) value
                      (:none) None
                    assert= session $ match (calcit.core/get twig :session)
                      (:some value) value
                      (:none) None
                    assert= false $ match (calcit.core/get twig :logged-in?)
                      (:some value) value
                      (:none) None
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:expect-trap true) (:name |rejects-non-map-router-when-logged-in)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      db $ assoc
                        decode-map-as schema/database $ Map Tag Dynamic
                        , :users $ {}
                          |u1 $ assoc schema/user :id |u1
                      session $ assoc
                        decode-map-as (assoc schema/session :user-id |u1) (Map Tag Dynamic)
                        , :router |invalid-router
                    twig-container db session $ []
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |profile-preserves-mixed-session-keys)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      user $ assoc (assoc schema/user :id |u1) :name |Alice
                      sessions $ {}
                        7 $ {} $ :user-id |u1
                        :guest $ {} $ :user-id None
                        |legacy $ {} $ :user-id |u1
                      db $ ->
                        decode-map-as schema/database $ Map Tag Dynamic
                        assoc :users $ {} $ |u1 user
                        assoc :sessions sessions
                      session $ assoc
                        decode-map-as (assoc schema/session :user-id |u1) (Map Tag Dynamic)
                        , :router $ {} (:name :profile) (:data None)
                      twig $ twig-container db session $ []
                    assert=
                      {} (7 |Alice) (:guest "|访客") (|legacy |Alice)
                      .unwrap $ schema/read-path twig $ [] :router :data
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:expect-trap true) (:name |profile-rejects-non-map-session)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      user $ assoc schema/user :id |u1
                      db $ ->
                        decode-map-as schema/database $ Map Tag Dynamic
                        assoc :users $ {} $ |u1 user
                        assoc :sessions $ {} $ 7 42
                      session $ assoc
                        decode-map-as (assoc schema/session :user-id |u1) (Map Tag Dynamic)
                        , :router $ {} (:name :profile) (:data None)
                    twig-container db session $ []
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |preserves-legacy-notes-map-boundary)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      base-user $ decode-map-as
                        {} (:id |u1) (:name |Alice)
                        Map Tag Dynamic
                      session $ assoc
                        decode-map-as (assoc schema/session :user-id |u1) (Map Tag Dynamic)
                        , :router $ {} (:name :notes)
                          :data $ {} (:year 2026) (:month 8)
                      check-user! $ fn (user)
                        fn-type $ Fn (Map Tag Dynamic) (-> Unit) (:open :decode)
                        let
                            db $ assoc
                              decode-map-as schema/database $ Map Tag Dynamic
                              , :users $ {} (|u1 user)
                            twig $ twig-container db session $ []
                          assert= ({})
                            .unwrap $ schema/read-path twig $ [] :router :data
                        , &unit
                    check-user! base-user
                    check-user! $ assoc base-user :notes None
                    check-user! $ assoc base-user :notes false
                    check-user! $ assoc base-user :notes 0
                    check-user! $ assoc base-user :notes |
                    check-user! $ assoc base-user :notes $ []
                    check-user! $ assoc base-user :notes $ {}
                  , &unit
              :tags $ #{} :option-leaf-contract :server
            %{} 'TestEntry (:name |preserves-logged-out-router-wire)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      db $ decode-map-as schema/database $ Map Tag Dynamic
                      base $ decode-map-as ({}) (Map Tag Dynamic)
                      check-router! $ fn (session expected)
                        fn-type $ Fn (Map Tag Dynamic) Dynamic (-> Unit) (:open :decode)
                        let
                            twig $ twig-container db session $ []
                          assert= (Some expected) (get twig :router)
                          assert= (Some session) (get twig :session)
                          assert= (Some false) (get twig :logged-in?)
                        , &unit
                    check-router! base None
                    check-router! (assoc base :router None) None
                    check-router! (assoc base :router false) false
                    check-router! (assoc base :router 0) 0
                    check-router! (assoc base :router |) |
                    check-router!
                      assoc base :router $ [] 1
                      [] 1
                    check-router!
                      assoc base :router $ {} $ :extension 7
                      {} $ :extension 7
                  , &unit
              :tags $ #{} :option-wire-contract :server
            %{} 'TestEntry
              :name |preserves-router-validation-order-and-today-wire
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:open :decode)
                  let
                      db $ assoc
                        decode-map-as schema/database $ Map Tag Dynamic
                        , :users $ {}
                          |u1 $ assoc schema/user :id |u1
                      session $ decode-map-as (assoc schema/session :user-id |u1) (Map Tag Dynamic)
                      valid-session $ assoc session :router $ {} (:name :future-route)
                      check-today! $ fn (candidate expected)
                        fn-type $ Fn (Map Tag Dynamic) Dynamic (-> Unit) (:open :decode)
                        let
                            twig $ twig-container candidate valid-session $ []
                          assert= (Some expected) (get twig :today)
                        , &unit
                    check-today! (dissoc db :today) None
                    check-today! (assoc db :today None) None
                    check-today! (assoc db :today false) false
                    check-today! (assoc db :today 0) 0
                    check-today! (assoc db :today |) |
                  , &unit
              :tags $ #{} :option-wire-contract :server
        'twig-members $ %{} 'CodeEntry
          :code $ quote $ defn twig-members (sessions users)
            -> sessions $ filter-map-kv $ fn (k session)
              fn-type $ Fn K (Map Tag S)
                -> $ MapEntryDecision K String
              let
                  username $ match (.get session :user-id)
                    (:none) "|访客"
                    (:some raw-id)
                      match (try-decode-map-as raw-id String)
                        (:err _) "|访客"
                        (:ok user-id)
                          match (.get users user-id)
                            (:none) "|访客"
                            (:some user)
                              match (.get user :name)
                                (:none) "|访客"
                                (:some value)
                                  if (&= value None) "|访客" $ decode-map-as value String
                MapEntryDecision :keep k username
          :schema $ quote $ Fn
            Map K $ Map Tag S
            Map String $ Map Tag U
            -> $ Map K String
            :generics K S U
          :tests $ []
            %{} 'TestEntry (:name |keeps-guests-and-original-session-keys)
              :code $ quote $ let
                  users $ {}
                    |alice $ {} $ :name |Alice
                    |empty $ {} $ :name |
                  numeric-sessions $ decode-map-as
                    {}
                      7 $ {} $ :user-id |alice
                      8 $ {} $ :user-id None
                      9 $ {} $ :user-id |missing
                      10 $ {} $ :user-id |empty
                    Map Number $ Map Tag Dynamic
                  string-sessions $ {} $ |guest
                    {} $ :user-id None
                assert=
                  {} (7 |Alice) (8 "|访客") (9 "|访客") (10 |)
                  twig-members numeric-sessions users
                assert=
                  {} $ |guest "|访客"
                  twig-members string-sessions users
            %{} 'TestEntry
              :expect-trap "|decode-map-as failed at $: expected string, got number"
              :name |rejects-non-string-member-names
              :code $ quote $ do
                twig-members
                  {} $ 7 $ {} (:user-id |alice)
                  {} $ |alice $ {} (:name 42)
                , &unit
            %{} 'TestEntry (:name |preserves-guest-and-string-user-key-boundaries)
              :code $ quote $ let
                  users $ decode-map-as
                    {}
                      |alice $ {} $ :name |Alice
                      |empty $ {} $ :name |
                      | $ {} $ :name |Empty-id
                      |nil-name $ {} $ :name None
                      |missing-name $ {}
                    Map String $ Map Tag Dynamic
                  sessions $ decode-map-as
                    {}
                      1 $ {}
                      2 $ {} $ :user-id None
                      3 $ {} $ :user-id false
                      4 $ {} $ :user-id 0
                      5 $ {} $ :user-id |
                      6 $ {} $ :user-id |alice
                      7 $ {} $ :user-id |empty
                      8 $ {} $ :user-id |nil-name
                      9 $ {} $ :user-id |missing-name
                      10 $ {} $ :user-id |unknown
                      11 $ {} $ :user-id true
                      12 $ {} $ :user-id :alice
                    Map Number $ Map Tag Dynamic
                assert=
                  {} (1 "|访客") (2 "|访客") (3 "|访客") (4 "|访客") (5 |Empty-id) (6 |Alice) (7 |) (8 "|访客") (9 "|访客") (10 "|访客") (11 "|访客") (12 "|访客")
                  twig-members sessions users
                assert=
                  {} $ |session |Alice
                  twig-members
                    {} $ |session $ {} (:user-id |alice)
                    , users
              :tags $ #{} :member-key-contract :server
            %{} 'TestEntry
              :expect-trap "|decode-map-as failed at $: expected string, got bool"
              :name |preserves-invalid-name-decoder-errors
              :code $ quote $ do
                twig-members
                  {} $ 7 $ {} (:user-id |alice)
                  {} $ |alice $ {} (:name false)
                , &unit
              :tags $ #{} :member-key-contract :server
            %{} 'TestEntry
              :expect-trap "|decode-map-as failed at $: expected string, got bool"
              :name |preserves-invalid-name-decoder-error-true
              :code $ quote $ do
                twig-members
                  {} $ 7 $ {} (:user-id |alice)
                  {} $ |alice $ {} (:name true)
                , &unit
              :tags $ #{} :member-key-contract :server
            %{} 'TestEntry
              :expect-trap "|decode-map-as failed at $: expected string, got number"
              :name |preserves-invalid-name-decoder-error-number
              :code $ quote $ do
                twig-members
                  {} $ 7 $ {} (:user-id |alice)
                  {} $ |alice $ {} (:name 0)
                , &unit
              :tags $ #{} :member-key-contract :server
            %{} 'TestEntry
              :expect-trap "|decode-map-as failed at $: expected string, got tag"
              :name |preserves-invalid-name-decoder-error-tag
              :code $ quote $ do
                twig-members
                  {} $ 7 $ {} (:user-id |alice)
                  {} $ |alice $ {} (:name :invalid)
                , &unit
              :tags $ #{} :member-key-contract :server
            %{} 'TestEntry
              :expect-trap "|decode-map-as failed at $: expected string, got list"
              :name |preserves-invalid-name-decoder-error-list
              :code $ quote $ do
                twig-members
                  {} $ 7 $ {} (:user-id |alice)
                  {} $ |alice $ {}
                    :name $ []
                , &unit
              :tags $ #{} :member-key-contract :server
            %{} 'TestEntry
              :expect-trap "|decode-map-as failed at $: expected string, got map"
              :name |preserves-invalid-name-decoder-error-map
              :code $ quote $ do
                twig-members
                  {} $ 7 $ {} (:user-id |alice)
                  {} $ |alice $ {}
                    :name $ {}
                , &unit
              :tags $ #{} :member-key-contract :server
        'twig-notes-by-month $ %{} 'CodeEntry
          :code $ quote $ defn twig-notes-by-month (data notes)
            let
                year $ :year data
                month $ inc $ :month data
              -> notes (identity)
                &map:filter-kv $ fn (k task)
                  let
                      fields $ decode-map-as task $ Map Tag Dynamic
                      time $ extract-time $ Date0 :date
                        match (calcit.core/get fields :time)
                          (:some value) (decode-map-as value 'Number)
                          (:none) (decode-map-as None 'Number)
                    and
                      match (calcit.core/get time :year)
                        (:some value) (= year value)
                        (:none) false
                      match (calcit.core/get time :month)
                        (:some value) (= month value)
                        (:none) false
          :schema $ quote $ Fn schema/NotesRoute (Map K N)
            -> $ Map K N
            :generics K N
          :tests $ [] $ %{} 'TestEntry (:name |filters-persisted-note-by-month)
            :code $ quote $ let
                stamp $ get-timestamp $ from-ymd 2026 9 25
                result $ twig-notes-by-month (schema/NotesRoute :year 2026 :month 8)
                  {} $ |n1 $ {} (:time stamp) (:text |test)
              assert= 1 $ count result
            :tags $ #{} :server
        'twig-tasks-by-week $ %{} 'CodeEntry
          :code $ quote $ defn twig-tasks-by-week (data tasks)
            let
                start-time $ parse-date (:start data) "|%Y-%m-%dT%H:%M:%S %z"
                end-time $ parse-date (:end data) "|%Y-%m-%dT%H:%M:%S %z"
              -> tasks (identity)
                &map:filter-kv $ fn (k task)
                  let
                      fields $ decode-map-as task $ Map Tag Dynamic
                      t $ match (calcit.core/get fields :finished-time)
                        (:some value) (decode-map-as value 'Number)
                        (:none) (decode-map-as None 'Number)
                    and
                      &> t $ get-timestamp start-time
                      &< t $ get-timestamp end-time
          :schema $ quote $ Fn schema/HistoryRoute (Map K T)
            -> $ Map K T
            :generics K T
          :tests $ [] $ %{} 'TestEntry (:name |preserves-exclusive-range-and-task-data)
            :code $ quote $ let
                route $ schema/HistoryRoute :year 2026 :week 40 :start "|2026-09-21T00:00:00 +0000" :end "|2026-09-28T00:00:00 +0000"
                start $ get-timestamp $ parse-date (:start route) "|%Y-%m-%dT%H:%M:%S %z"
                end $ get-timestamp $ parse-date (:end route) "|%Y-%m-%dT%H:%M:%S %z"
                task $ {}
                  :finished-time $ + start 1
                  :text |kept
                  :extra |preserved
                tasks $ {}
                  |start $ {} (:finished-time start) (:text |start)
                  |middle task
                  |end $ {} (:finished-time end) (:text |end)
              assert=
                {} $ |middle task
                twig-tasks-by-week route tasks
            :tags $ #{} :server
        'week-millis $ %{} 'CodeEntry
          :code $ quote $ def week-millis (* 7 24 3600 1000)
          :schema $ quote Number
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.container $ :require
          app.twig.user :refer $ twig-user
          calcit.std.rand :refer $ rand-hex-color!
          app.schema :as schema
          calcit.std.date :refer $ Date0 extract-time from-ywd from-ymd format-time get-timestamp parse-time
    'app.twig.user $ %{} 'FileEntry
      :defs $ {} $ 'twig-user
        %{} 'CodeEntry
          :code $ quote $ defn twig-user (user)
            -> user (.dissoc :password) (.dissoc :tasks)
          :schema $ quote $ Fn (Map Tag V)
            -> $ Map Tag V
            :generics V
          :tests $ [] $ %{} 'TestEntry (:name |omits-private-and-task-fields)
            :code $ quote $ assert=
              {} $ :name |Alice
              twig-user $ {} (:name |Alice) (:password |secret)
                :tasks $ {}
            :tags $ #{} :server
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.twig.user
    'app.updater $ %{} 'FileEntry
      :defs $ {}
        'replay-updater $ %{} 'CodeEntry
          :code $ quote $ defn replay-updater (db op sid op-id op-time)
            let
                typed-op $ match (schema/decode-operation-edn op)
                  (:ok decoded) decoded
                  (:err err)
                    raise $ str "|Invalid replay op: " err
                typed-sid $ match sid
                  (:number n) n
                  _ $ raise $ str "|Invalid replay sid: " sid
                typed-op-id $ match op-id
                  (:string s) s
                  _ $ raise $ str "|Invalid replay op-id: " op-id
                typed-op-time $ match op-time
                  (:number n) n
                  _ $ raise $ str "|Invalid replay op-time: " op-time
              updater db typed-op typed-sid typed-op-id typed-op-time
          :schema $ quote $ Fn schema/DatabaseRecord EdnValue EdnValue EdnValue EdnValue (-> schema/DatabaseRecord) (:features :io)
          :tests $ [] $ %{} 'TestEntry (:name |replay-today)
            :code $ quote $ let
                op $ schema/Op :today |2026-10-12
                wire-op $ .unwrap $ edn:parse "|[] :today |2026-10-12"
              assert= (updater schema/empty-database op 1 |op-1 1)
                replay-updater schema/empty-database wire-op (EdnValue :number 1) (EdnValue :string |op-1) (EdnValue :number 1)
            :tags $ #{} :unit
        'updater $ %{} 'CodeEntry
          :code $ quote $ defn updater (db op sid op-id op-time)
            match op
              (:today op-data) (misc/set-today db op-data sid op-id op-time)
              (:session/connect) (session/connect db sid op-id op-time)
              (:session/disconnect) (session/disconnect db sid op-id op-time)
              (:session/remove-message op-data) (session/remove-message db op-data sid op-id op-time)
              (:user/log-in op-data) (user/log-in db op-data sid op-id op-time)
              (:user/sign-up op-data) (user/sign-up db op-data sid op-id op-time)
              (:user/log-out) (user/log-out db sid op-id op-time)
              (:router/change op-data) (router/change db op-data sid op-id op-time)
              (:task/create-working op-data) (task/create-working db op-data sid op-id op-time)
              (:task/remove-working op-data) (task/remove-working db op-data sid op-id op-time)
              (:task/finish-working op-data) (task/finish-working db op-data sid op-id op-time)
              (:task/update-working op-data) (task/update-working db op-data sid op-id op-time)
              (:task/touch-working op-data) (task/touch-working db op-data sid op-id op-time)
              (:task/put-back op-data) (task/put-back db op-data sid op-id op-time)
              (:task/pend op-data) (task/pend db op-data sid op-id op-time)
              (:note/add op-data) (note/add-note db op-data sid op-id op-time)
              (:note/edit op-data) (note/edit-note db op-data sid op-id op-time)
              (:note/remove op-data) (note/remove-note db op-data sid op-id op-time)
              _ $ do (eprintln "|Unknown op:" op) db
          :schema $ quote $ Fn schema/DatabaseRecord schema/Op Number String Number (-> schema/DatabaseRecord) (:features :io)
          :tests $ []
            %{} 'TestEntry (:name |typed-business-lifecycle)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io) (:open :decode)
                  let
                      connected $ updater schema/empty-database (schema/Op :session/connect) 7 |connect 1
                      signed $ updater connected
                        schema/Op :user/sign-up $ [] |Alice |secret
                        , 7 |u1 2
                      created $ updater signed (schema/Op :task/create-working |first) 7 |t1 3
                      edited $ updater created
                        schema/Op :task/update-working $ schema/TaskEdit :id |t1 :text |edited
                        , 7 |edit 4
                      finished $ updater edited (schema/Op :task/finish-working |t1) 7 |finish 5
                      restored $ updater finished (schema/Op :task/put-back |t1) 7 |restore 6
                      with-note $ updater restored (schema/Op :note/add |note) 7 |n1 7
                      note-edited $ updater with-note
                        schema/Op :note/edit $ schema/NoteEdit :id |n1 :text |new-note
                        , 7 |edit-note 8
                      legacy $ schema/database-to-map note-edited
                      removed $ updater note-edited (schema/Op :note/remove |n1) 7 |remove-note 9
                      logged-out $ updater removed (schema/Op :user/log-out) 7 |logout 10
                      logged-in $ updater logged-out
                        schema/Op :user/log-in $ [] |Alice |secret
                        , 7 |login 11
                      disconnected $ updater logged-in (schema/Op :session/disconnect) 7 |disconnect 12
                    assert= (Some |edited)
                      schema/read-path legacy $ [] :users |u1 :tasks :working |t1 :text
                    assert= (Some 6)
                      schema/read-path legacy $ [] :users |u1 :tasks :working |t1 :touched-time
                    assert= (Some |new-note)
                      schema/read-path legacy $ [] :users |u1 :notes |n1 :text
                    assert= (Some |u1)
                      schema/read-path (schema/database-to-map logged-in) ([] :sessions 7 :user-id)
                    assert= None $ schema/read-path (schema/database-to-map removed) ([] :users |u1 :notes |n1)
                    assert= logged-out $ updater logged-out (schema/Op :task/create-working |forbidden) 7 |bad 12
                    assert= disconnected $ updater disconnected (schema/Op :note/add |late) 7 |bad 13
                    assert= disconnected $ updater disconnected
                      schema/Op :user/sign-up $ [] |Bob |secret
                      , 7 |bad 14
                  , &unit
              :tags $ #{} :server
            %{} 'TestEntry (:name |authentication-and-missing-records)
              :code $ quote $
                fn ()
                  fn-type $ Fn (-> Unit) (:features :io) (:open :decode)
                  let
                      connected $ updater schema/empty-database (schema/Op :session/connect) 7 |connect 1
                      signed $ updater connected
                        schema/Op :user/sign-up $ [] |Alice |secret
                        , 7 |u1 2
                      logged-out $ updater signed (schema/Op :user/log-out) 7 |logout 3
                      wrong $ updater logged-out
                        schema/Op :user/log-in $ [] |Alice |wrong
                        , 7 |wrong 4
                      duplicate $ updater wrong
                        schema/Op :user/sign-up $ [] |Alice |secret
                        , 7 |duplicate 5
                      legacy $ schema/database-to-map duplicate
                    assert= None $ schema/read-path legacy $ [] :sessions 7 :user-id
                    assert= 1 $ count $ :users duplicate
                    assert= (Some "|Wrong password for Alice")
                      schema/read-path legacy $ [] :sessions 7 :messages |wrong :text
                    assert= (Some "|Name is taken: Alice")
                      schema/read-path legacy $ [] :sessions 7 :messages |duplicate :text
                    assert= signed $ updater signed (schema/Op :task/touch-working |absent) 7 |op 6
                    assert= signed $ updater signed (schema/Op :task/pend |absent) 7 |op 6
                    assert= signed $ updater signed (schema/Op :task/finish-working |absent) 7 |op 6
                    assert= signed $ updater signed
                      schema/Op :note/edit $ schema/NoteEdit :id |absent :text |x
                      , 7 |op 6
                  , &unit
              :tags $ #{} :server
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater $ :require (app.updater.session :as session) (app.updater.user :as user) (app.updater.router :as router) (app.updater.misc :as misc) (app.updater.task :as task) (app.updater.note :as note) (app.schema :as schema)
          respo-message.updater :refer $ update-messages
    'app.updater.misc $ %{} 'FileEntry
      :defs $ {} $ 'set-today
        %{} 'CodeEntry
          :code $ quote $ defn set-today (db op-data sid op-id op-time)
            struct-with db $ :today op-data
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
          :tests $ []
            %{} 'TestEntry (:name |preserves-other-fields)
              :code $ quote $ let
                  db $ schema/test-database
                  updated $ set-today db |2026-09-27 7 |op 1
                assert= |2026-09-27 $ :today updated
                assert= (:users db) (:users updated)
                assert= (:sessions db) (:sessions updated)
              :tags $ #{} :server
            %{} 'TestEntry (:name |adds-missing-today)
              :code $ quote $ let
                  loaded $ assert-type
                    match
                      schema/load-database $ {}
                      (:ok value) value
                      (:err message) (raise message)
                    , schema/DatabaseRecord
                  updated $ set-today loaded |2026-09-27 7 |op 1
                assert= |2026-09-27 $ :today updated
              :tags $ #{} :server
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.misc $ :require (app.schema :as schema)
    'app.updater.note $ %{} 'FileEntry
      :defs $ {}
        'add-note $ %{} 'CodeEntry
          :code $ quote $ defn add-note (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              struct-with user-record $ :notes $ assoc (:notes user-record) op-id (schema/NoteRecord :id op-id :text op-data :time op-time)
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
        'edit-note $ %{} 'CodeEntry
          :code $ quote $ defn edit-note (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              match
                get (:notes user-record) (:id op-data)
                (:none) user-record
                (:some note)
                  struct-with user-record $ :notes $ assoc (:notes user-record) (:id op-data)
                    struct-with note $ :text $ :text op-data
          :schema $ quote $ Fn schema/DatabaseRecord schema/NoteEdit Number String Number (-> schema/DatabaseRecord)
        'remove-note $ %{} 'CodeEntry
          :code $ quote $ defn remove-note (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              struct-with user-record $ :notes $ .dissoc (:notes user-record) op-data
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.note $ :require (app.schema :as schema)
    'app.updater.router $ %{} 'FileEntry
      :defs $ {} $ 'change
        %{} 'CodeEntry
          :code $ quote $ defn change (db op-data sid op-id op-time)
            schema/update-session db sid $ fn (session-record)
              struct-with session-record $ :router op-data
          :schema $ quote $ Fn schema/DatabaseRecord schema/Route Number String Number (-> schema/DatabaseRecord)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.router $ :require (app.schema :as schema)
    'app.updater.session $ %{} 'FileEntry
      :defs $ {}
        'connect $ %{} 'CodeEntry
          :code $ quote $ defn connect (db sid op-id op-time)
            struct-with db $ :sessions $ assoc (:sessions db) sid (schema/new-session sid)
          :schema $ quote $ Fn schema/DatabaseRecord Number String Number (-> schema/DatabaseRecord)
          :tests $ [] $ %{} 'TestEntry (:name |initializes-session-and-preserves-other-fields)
            :code $ quote $ let
                db $ schema/test-database
                updated $ connect db 9 |op 1
              assert= (:users db) (:users updated)
              assert= (:today db) (:today updated)
              assert=
                get (:sessions db) 7
                get (:sessions updated) 7
              assert=
                Some $ schema/new-session 9
                get (:sessions updated) 9
            :tags $ #{} :server
        'disconnect $ %{} 'CodeEntry
          :code $ quote $ defn disconnect (db sid op-id op-time)
            struct-with db $ :sessions $ .dissoc (:sessions db) sid
          :schema $ quote $ Fn schema/DatabaseRecord Number String Number (-> schema/DatabaseRecord)
          :tests $ [] $ %{} 'TestEntry (:name |removes-only-target-session)
            :code $ quote $ let
                db $ schema/test-database
                updated $ disconnect db 7 |op 1
              assert= None $ get (:sessions updated) 7
              assert=
                get (:sessions db) 8
                get (:sessions updated) 8
              assert= (:users db) (:users updated)
            :tags $ #{} :server
        'remove-message $ %{} 'CodeEntry
          :code $ quote $ defn remove-message (db op-data sid op-id op-time)
            schema/update-session db sid $ fn (session-record)
              struct-with session-record $ :messages $ .dissoc (:messages session-record) op-data
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
          :tests $ []
            %{} 'TestEntry (:name |removes-only-target-session-message)
              :code $ quote $ let
                  db $ schema/test-database
                  updated $ remove-message db |m1 7 |op 1
                  session-record $
                    get (:sessions updated) 7
                    , .unwrap
                assert= None $ get (:messages session-record) |m1
                assert=
                  Some $ schema/NotificationRecord :id |m2 :text |keep
                  get (:messages session-record) |m2
                assert=
                  get (:sessions db) 8
                  get (:sessions updated) 8
                assert= updated $ remove-message updated |m1 7 |op 2
              :tags $ #{} :server
            %{} 'TestEntry (:name |missing-session-is-no-op)
              :code $ quote $ let
                  db $ schema/test-database
                assert= db $ remove-message db |m1 99 |op 1
              :tags $ #{} :server
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.session $ :require (app.schema :as schema)
    'app.updater.task $ %{} 'FileEntry
      :defs $ {}
        'create-working $ %{} 'CodeEntry
          :code $ quote $ defn create-working (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              let
                  tasks $ :tasks user-record
                  task $ schema/TaskRecord :id op-id :text op-data :detail | :pending? false :created-time $ Some op-time
                struct-with user-record $ :tasks $ struct-with tasks
                  :working $ assoc (:working tasks) op-id task
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
        'finish-working $ %{} 'CodeEntry
          :code $ quote $ defn finish-working (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              let
                  tasks $ :tasks user-record
                match
                  get (:working tasks) op-data
                  (:none) user-record
                  (:some task)
                    struct-with user-record $ :tasks $ struct-with tasks
                      :working $ .dissoc (:working tasks) op-data
                      :finished $ assoc (:finished tasks) op-data $ struct-with task
                        :finished-time $ Some op-time
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
        'pend $ %{} 'CodeEntry
          :code $ quote $ defn pend (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              let
                  tasks $ :tasks user-record
                  id op-data
                match
                  get (:working tasks) id
                  (:none) user-record
                  (:some task)
                    struct-with user-record $ :tasks $ struct-with tasks
                      :working $ assoc (:working tasks) id $ struct-with task
                        :pending? $ not $ :pending? task
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
          :tests $ [] $ %{} 'TestEntry (:name |toggles-pending-and-preserves-other-tasks)
            :code $ quote $
              fn ()
                fn-type $ Fn (-> Unit) (:open :decode)
                let
                    db $ schema/test-database
                    once $ pend db |t1 7 |op1 1
                    twice $ pend once |t1 7 |op2 2
                    legacy $ schema/database-to-map once
                  assert= (Some true)
                    schema/read-path legacy $ [] :users |u1 :tasks :working |t1 :pending?
                  assert= db twice
                  assert= (Some true)
                    schema/read-path (schema/database-to-map twice) ([] :users |u1 :tasks :working |t2 :pending?)
                , &unit
            :tags $ #{} :server
        'put-back $ %{} 'CodeEntry
          :code $ quote $ defn put-back (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              let
                  tasks $ :tasks user-record
                match
                  get (:finished tasks) op-data
                  (:none) user-record
                  (:some task)
                    struct-with user-record $ :tasks $ struct-with tasks
                      :finished $ .dissoc (:finished tasks) op-data
                      :working $ assoc (:working tasks) op-data $ struct-with task
                        :touched-time $ Some op-time
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
        'remove-working $ %{} 'CodeEntry
          :code $ quote $ defn remove-working (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              let
                  tasks $ :tasks user-record
                struct-with user-record $ :tasks $ struct-with tasks
                  :working $ .dissoc (:working tasks) op-data
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
          :tests $ [] $ %{} 'TestEntry (:name |removes-only-new-fixture-task)
            :code $ quote $
              fn ()
                fn-type $ Fn (-> Unit) (:open :decode)
                let
                    db $ schema/test-database
                    updated $ schema/database-to-map $ remove-working db |t1 7 |op 1
                    original $ schema/database-to-map db
                  assert= None $ schema/read-path updated $ [] :users |u1 :tasks :working |t1
                  assert=
                    schema/read-path original $ [] :users |u1 :tasks :working |t2
                    schema/read-path updated $ [] :users |u1 :tasks :working |t2
                , &unit
            :tags $ #{} :server
        'touch-working $ %{} 'CodeEntry
          :code $ quote $ defn touch-working (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              let
                  tasks $ :tasks user-record
                  id op-data
                match
                  get (:working tasks) id
                  (:none) user-record
                  (:some task)
                    struct-with user-record $ :tasks $ struct-with tasks
                      :working $ assoc (:working tasks) id $ struct-with task
                        :touched-time $ Some op-time
          :schema $ quote $ Fn schema/DatabaseRecord String Number String Number (-> schema/DatabaseRecord)
        'update-working $ %{} 'CodeEntry
          :code $ quote $ defn update-working (db op-data sid op-id op-time)
            schema/update-user db sid $ fn (user-record)
              let
                  tasks $ :tasks user-record
                  id $ :id op-data
                match
                  get (:working tasks) id
                  (:none) user-record
                  (:some task)
                    struct-with user-record $ :tasks $ struct-with tasks
                      :working $ assoc (:working tasks) id $ struct-with task
                        :text $ :text op-data
          :schema $ quote $ Fn schema/DatabaseRecord schema/TaskEdit Number String Number (-> schema/DatabaseRecord)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.task $ :require (app.schema :as schema)
    'app.updater.user $ %{} 'FileEntry
      :defs $ {}
        'log-in $ %{} 'CodeEntry
          :code $ quote $ defn log-in (db op-data sid op-id op-time)
            if
              and
                = 2 $ count op-data
                contains? (:sessions db) sid
              let
                  username $
                    nth op-data 0
                    , .unwrap
                  password $
                    nth op-data 1
                    , .unwrap
                  existing $ find
                    -> (:users db) (.distinct-values) (.to-list)
                    fn (user-record)
                      = username $ :name user-record
                match existing
                  (:none)
                    schema/add-session-message db sid op-id $ str "|No user named: " username
                  (:some user-record)
                    if
                      match (:password user-record)
                        (:some digest)
                          = digest $ md5 password
                        (:none) false
                      schema/update-session db sid $ fn (session-record)
                        struct-with session-record $ :user-id $ Some (:id user-record)
                      schema/add-session-message db sid op-id $ str "|Wrong password for " username
              , db
          :schema $ quote $ Fn schema/DatabaseRecord (List String) Number String Number (-> schema/DatabaseRecord)
        'log-out $ %{} 'CodeEntry
          :code $ quote $ defn log-out (db sid op-id op-time)
            schema/update-session db sid $ fn (session-record)
              struct-with session-record $ :user-id None
          :schema $ quote $ Fn schema/DatabaseRecord Number String Number (-> schema/DatabaseRecord)
        'sign-up $ %{} 'CodeEntry
          :code $ quote $ defn sign-up (db op-data sid op-id op-time)
            if
              and
                = 2 $ count op-data
                contains? (:sessions db) sid
              let
                  username $
                    nth op-data 0
                    , .unwrap
                  password $
                    nth op-data 1
                    , .unwrap
                  existing $ find
                    -> (:users db) (.distinct-values) (.to-list)
                    fn (user-record)
                      = username $ :name user-record
                match existing
                  (:some _)
                    schema/add-session-message db sid op-id $ str "|Name is taken: " username
                  (:none)
                    let
                        user-record $ schema/UserRecord :id op-id :name username :nickname (Some username) :avatar None :password
                          Some $ md5 password
                          , :tasks
                            schema/UserTasks :working ({}) :pending ({}) :finished $ {}
                            , :notes $ {}
                        with-user $ struct-with db $ :users
                          assoc (:users db) op-id user-record
                      schema/update-session with-user sid $ fn (session-record)
                        struct-with session-record $ :user-id $ Some op-id
              , db
          :schema $ quote $ Fn schema/DatabaseRecord (List String) Number String Number (-> schema/DatabaseRecord)
          :tests $ [] $ %{} 'TestEntry (:name |new-user-retains-default-collections)
            :code $ quote $ let
                db $ struct-with schema/empty-database $ :sessions
                  {} $ 7 $ schema/new-session 7
                updated $ sign-up db ([] |Alice |secret) 7 |u1 1
                user-record $
                  get (:users updated) |u1
                  , .unwrap
                session-record $
                  get (:sessions updated) 7
                  , .unwrap
              assert= (Some |u1) (:user-id session-record)
              assert= ({}) (:notes user-record)
              assert= ({})
                :working $ :tasks user-record
              assert= ({})
                :finished $ :tasks user-record
            :tags $ #{} :server
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.updater.user $ :require
          cumulo-util.core :refer $ find-first
          app.schema :as schema
          calcit.std.pure :refer $ md5
    'app.wasi-host $ %{} 'FileEntry
      :defs $ {}
        '*ctrl-c-task $ %{} 'CodeEntry (:doc "|Signal listener task handle.")
          :code $ quote $ defref *ctrl-c-task
            assert-type None $ Option FfiTask
          :schema $ quote $ Ref (Option FfiTask)
        '*host-task $ %{} 'CodeEntry (:doc "|Running WASI realtime host task handle.")
          :code $ quote $ defref *host-task
            assert-type None $ Option FfiTask
          :schema $ quote $ Ref (Option FfiTask)
        'env-port $ %{} 'CodeEntry
          :doc "|Read TCP listen port from PORT or port environment variables."
          :code $ quote $ defn env-port (default-port)
            let
                raw $ match (get-env |PORT)
                  (:some v) v
                  (:none)
                    .unwrap-or (get-env |port) |
              if (empty? raw) default-port $ result:unwrap-or (parse-float raw) default-port
          :schema $ quote $ Fn Number (-> Number) (:features :io)
        'env-str $ %{} 'CodeEntry (:doc "|Read environment variable string with fallback.")
          :code $ quote $ defn env-str (k fallback)
            match (get-env k)
              (:some v)
                if (empty? v) fallback v
              (:none) fallback
          :schema $ quote $ Fn String String (-> String) (:features :io)
        'main! $ %{} 'CodeEntry
          :doc "|Start Timegrass WASI realtime component server via calcit-wss."
          :code $ quote $ defn main! ()
            let
                component-path $ env-str |TIMEGRASS_COMPONENT |.calcit/wasi-out/program.wasm
                storage-path $ env-str |TIMEGRASS_STORAGE |storage.cirru
                host $ env-str |HOST |127.0.0.1
                port $ env-port 11009
                cfg $ RealtimeHostConfig :component-path component-path :storage-path (Some storage-path) :host host :port port :max-memory-bytes 16777216
                task $ wss-serve-realtime-component! cfg $ fn (event)
                  match event
                    (:listening ws-url health-url) (println "|Timegrass WASI host listening on" ws-url health-url |storage: storage-path)
                    (:snapshot-saved count) (println "|Timegrass snapshot saved:" count)
                    (:error msg)
                      do
                        match (deref *ctrl-c-task)
                          (:some ct) (.cancel-with! ct :host-error)
                          (:none) &unit
                        raise msg
                ctrl-task $ on-ctrl-c! on-exit!
              reset! *host-task $ Some task
              reset! *ctrl-c-task $ Some ctrl-task
              , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'on-exit! $ %{} 'CodeEntry (:doc "|Gracefully cancel WASI host on Ctrl-C.")
          :code $ quote $ defn on-exit! ()
            match @*host-task
              (:some t) (.cancel-with! t :sigint)
              (:none) &unit
            reset! *host-task None
            reset! *ctrl-c-task None
            println "|Timegrass WASI host exited."
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry (:doc "|Reload hook stub.")
          :code $ quote $ defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi-host $ :require
          calcit.std.process :refer $ on-ctrl-c!
          wss.wasi :refer $ wss-serve-realtime-component! RealtimeHostConfig
    'app.wasi-model $ %{} 'FileEntry
      :defs $ {}
        'ApplyOutcome $ %{} 'CodeEntry
          :doc "|Pure state transition outcome plus dirty persistence flag."
          :code $ quote $ defstruct ApplyOutcome (:db app.wasi-model/TimegrassDb) (:dirty Bool)
          :schema $ quote StructDef
        'ClientMsg $ %{} 'CodeEntry
          :doc "|Closed client synchronization and operation envelope matching app.schema/ClientMessage."
          :code $ quote $ defenum ClientMsg (:sync/active Number) (:sync/heartbeat Number) (:sync/idle Number) (:sync/resume Number) (:sync/ack Number)
            :dispatch $ cumulo-reel.core/ReelOp app.wasi-model/WireOp
            :ping
          :schema $ quote EnumDef
        'ClientTwigView $ %{} 'CodeEntry
          :code $ quote $ defstruct ClientTwigView (:logged-in? Bool) (:session app.wasi-model/TimegrassSession) (:reel-length Number)
            :user $ Option app.wasi-model/TimegrassUser
            :router diff/TwigVal
            :count $ Option Number
            :color $ Option String
            :today $ Option String
            :impls diff/ToTwigVal
          :schema $ quote StructDef
        'ClientTwigView-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl ClientTwigView diff/ToTwigVal (.to-twig-val client-twig-view->twig-val)
          :schema $ quote Impl
        'HistoryRoute $ %{} 'CodeEntry (:doc "|Closed :history route payload.")
          :code $ quote $ defstruct HistoryRoute (:year Number) (:week Number) (:start String) (:end String) (:impls diff/ToTwigVal)
          :schema $ quote StructDef
        'HistoryRoute-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl HistoryRoute diff/ToTwigVal (.to-twig-val twig-history-route-map)
          :schema $ quote Impl
        'NoteEdit $ %{} 'CodeEntry (:doc "|Closed payload for :note/edit.")
          :code $ quote $ defstruct NoteEdit (:id String) (:text String)
          :schema $ quote StructDef
        'NoteRecord $ %{} 'CodeEntry
          :doc "|Closed note entity for Timegrass WASI component."
          :code $ quote $ defstruct NoteRecord (:id String) (:text String) (:time Number)
            :updated-time $ Option Number
            :impls diff/ToTwigVal
          :schema $ quote StructDef
        'NoteRecord-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl NoteRecord diff/ToTwigVal (.to-twig-val twig-note)
          :schema $ quote Impl
        'NotesRoute $ %{} 'CodeEntry (:doc "|Closed :notes route payload.")
          :code $ quote $ defstruct NotesRoute (:year Number) (:month Number) (:impls diff/ToTwigVal)
          :schema $ quote StructDef
        'NotesRoute-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl NotesRoute diff/ToTwigVal (.to-twig-val twig-notes-route-map)
          :schema $ quote Impl
        'TaskEdit $ %{} 'CodeEntry (:doc "|Closed payload for :task/update-working.")
          :code $ quote $ defstruct TaskEdit (:id String) (:text String)
          :schema $ quote StructDef
        'TaskRecord $ %{} 'CodeEntry
          :doc "|Closed task entity for Timegrass WASI component."
          :code $ quote $ defstruct TaskRecord (:id String) (:text String) (:detail String) (:pending? Bool)
            :created-time $ Option Number
            :touched-time $ Option Number
            :finished-time $ Option Number
            :archived-time $ Option Number
            :impls diff/ToTwigVal
          :schema $ quote StructDef
        'TaskRecord-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl TaskRecord diff/ToTwigVal (.to-twig-val twig-task)
          :schema $ quote Impl
        'TimegrassDb $ %{} 'CodeEntry (:doc "|Closed root Timegrass database state.")
          :code $ quote $ defstruct TimegrassDb (:today String)
            :users $ Map String app.wasi-model/TimegrassUser
            :sessions $ Map Number app.wasi-model/TimegrassSession
          :schema $ quote StructDef
        'TimegrassRoute $ %{} 'CodeEntry (:doc "|Closed router enum matching Timegrass client.")
          :code $ quote $ defenum TimegrassRoute (:home) (:profile) (:history app.wasi-model/HistoryRoute) (:notes app.wasi-model/NotesRoute) (:impls diff/ToTwigVal)
          :schema $ quote EnumDef
        'TimegrassRoute-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl TimegrassRoute diff/ToTwigVal (.to-twig-val twig-session-route)
          :schema $ quote Impl
        'TimegrassSession $ %{} 'CodeEntry (:doc "|Closed Timegrass WebSocket session record.")
          :code $ quote $ defstruct TimegrassSession (:id Number)
            :user-id $ Option String
            :nickname $ Option String
            :router app.wasi-model/TimegrassRoute
            :messages $ Map String cumulo-reel.realtime/MessageRecord
            :impls diff/ToTwigVal
          :schema $ quote StructDef
        'TimegrassSession-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl TimegrassSession diff/ToTwigVal (.to-twig-val twig-session)
          :schema $ quote Impl
        'TimegrassUser $ %{} 'CodeEntry (:doc "|Closed persisted Timegrass user record.")
          :code $ quote $ defstruct TimegrassUser (:id String) (:name String)
            :nickname $ Option String
            :avatar $ Option String
            :password $ Option String
            :tasks app.wasi-model/UserTasks
            :notes $ Map String app.wasi-model/NoteRecord
            :impls diff/ToTwigVal
          :schema $ quote StructDef
        'TimegrassUser-ToTwigVal $ %{} 'CodeEntry
          :code $ quote $ defimpl TimegrassUser diff/ToTwigVal (.to-twig-val twig-user-view)
          :schema $ quote Impl
        'UserTasks $ %{} 'CodeEntry
          :doc "|Closed user task buckets (:working, :pending, :finished)."
          :code $ quote $ defstruct UserTasks
            :working $ Map String app.wasi-model/TaskRecord
            :pending $ Map String app.wasi-model/TaskRecord
            :finished $ Map String app.wasi-model/TaskRecord
          :schema $ quote StructDef
        'WireOp $ %{} 'CodeEntry (:doc "|Closed Timegrass business operation.")
          :code $ quote $ defenum WireOp (:today String) (:session/remove-message String) (:user/log-in cumulo-reel.realtime/CredentialsPair) (:user/sign-up cumulo-reel.realtime/CredentialsPair) (:user/log-out) (:router/change app.wasi-model/TimegrassRoute) (:task/create-working String) (:task/remove-working String) (:task/finish-working String) (:task/update-working app.wasi-model/TaskEdit) (:task/touch-working String) (:task/put-back String) (:task/pend String) (:note/add String) (:note/edit app.wasi-model/NoteEdit) (:note/remove String)
          :schema $ quote EnumDef
        'YearMonth $ %{} 'CodeEntry (:doc "|Gregorian UTC year and 1-based month pair.")
          :code $ quote $ defstruct YearMonth (:year Number) (:month Number)
          :schema $ quote StructDef
        'add-session-msg $ %{} 'CodeEntry (:doc "|Attach feedback notification to session.")
          :code $ quote $ defn add-session-msg (sess op-id text)
            let
                msgs $ assoc (:messages sess) op-id $ cr/MessageRecord :id op-id :text text
              TimegrassSession :id (:id sess) :user-id (:user-id sess) :nickname (:nickname sess) :router (:router sess) :messages msgs
          :schema $ quote $ Fn TimegrassSession String String (-> TimegrassSession)
        'append-opt-num-entry $ %{} 'CodeEntry (:doc "|Append optional numeric entry only when Some.")
          :code $ quote $ defn append-opt-num-entry (entries key-name v?)
            match v?
              (:none) entries
              (:some n)
                append entries $ edn/cat $ [] "|(:" key-name "| " (edn/fmt-num n) "|)"
          :schema $ quote $ Fn (List String) String (Option Number)
            -> $ List String
        'append-opt-str-entry $ %{} 'CodeEntry (:doc "|Append optional string entry only when Some.")
          :code $ quote $ defn append-opt-str-entry (entries key-name v?)
            match v?
              (:none) entries
              (:some s)
                append entries $ edn/cat $ [] "|(:" key-name "| " (edn/fmt-str s) "|)"
          :schema $ quote $ Fn (List String) String (Option String)
            -> $ List String
        'append-twig-opt-num $ %{} 'CodeEntry (:doc "|Append TwigEntry :number only when Some.")
          :code $ quote $ defn append-twig-opt-num (entries key-name v?)
            match v?
              (:none) entries
              (:some n)
                append entries $ diff/twig-entry-tag key-name $ diff/TwigVal :number n
          :schema $ quote $ Fn (List diff/TwigEntry) String (Option Number)
            -> $ List diff/TwigEntry
        'append-twig-opt-str $ %{} 'CodeEntry (:doc "|Append TwigEntry :string only when Some.")
          :code $ quote $ defn append-twig-opt-str (entries key-name v?)
            match v?
              (:none) entries
              (:some s)
                append entries $ diff/twig-entry-tag key-name $ diff/TwigVal :string s
          :schema $ quote $ Fn (List diff/TwigEntry) String (Option String)
            -> $ List diff/TwigEntry
        'apply-connect $ %{} 'CodeEntry (:doc "|Register a new session in TimegrassDb.")
          :code $ quote $ defn apply-connect (db sid)
            let
                next-db $ TimegrassDb :today (:today db) :users (:users db) :sessions $ assoc (:sessions db) sid (empty-session sid)
              ApplyOutcome :db next-db :dirty false
          :schema $ quote $ Fn TimegrassDb Number (-> ApplyOutcome)
        'apply-disconnect $ %{} 'CodeEntry (:doc "|Remove a closed session from TimegrassDb.")
          :code $ quote $ defn apply-disconnect (db sid)
            let
                next-db $ TimegrassDb :today (:today db) :users (:users db) :sessions $ dissoc (:sessions db) sid
              ApplyOutcome :db next-db :dirty false
          :schema $ quote $ Fn TimegrassDb Number (-> ApplyOutcome)
        'apply-router-change $ %{} 'CodeEntry (:doc "|Update session TimegrassRoute.")
          :code $ quote $ defn apply-router-change (db sid next-route)
            match
              &map:get (:sessions db) sid
              (:none) (ApplyOutcome :db db :dirty false)
              (:some sess)
                let
                    next-sess $ TimegrassSession :id (:id sess) :user-id (:user-id sess) :nickname (:nickname sess) :router next-route :messages $ :messages sess
                  update-sess db sid next-sess false
          :schema $ quote $ Fn TimegrassDb Number TimegrassRoute (-> ApplyOutcome)
        'apply-session-remove-message $ %{} 'CodeEntry (:doc "|Dismiss feedback message from session.")
          :code $ quote $ defn apply-session-remove-message (db sid mid)
            match
              &map:get (:sessions db) sid
              (:none) (ApplyOutcome :db db :dirty false)
              (:some sess)
                let
                    next-sess $ TimegrassSession :id (:id sess) :user-id (:user-id sess) :nickname (:nickname sess) :router (:router sess) :messages $ dissoc (:messages sess) mid
                  update-sess db sid next-sess false
          :schema $ quote $ Fn TimegrassDb Number String (-> ApplyOutcome)
        'apply-user-log-in $ %{} 'CodeEntry
          :doc "|Authenticate session against stored TimegrassUser and calcit.std.pure/md5."
          :code $ quote $ defn apply-user-log-in (db creds sid op-id)
            match
              &map:get (:sessions db) sid
              (:none) (ApplyOutcome :db db :dirty false)
              (:some sess)
                let
                    username $ :username creds
                    password $ :password creds
                    next-sess $ match
                      find-user-by-name (:users db) username
                      (:none)
                        add-session-msg sess op-id $ edn/cat $ [] "|No user named: " username
                      (:some u)
                        let
                            matched? $ match (:password u)
                              (:none) false
                              (:some digest)
                                &= digest $ md5 password
                          if matched?
                            TimegrassSession :id (:id sess) :user-id
                              Some $ :id u
                              , :nickname (:nickname sess) :router (:router sess) :messages $ :messages sess
                            add-session-msg sess op-id $ edn/cat $ [] "|Wrong password for " username
                  update-sess db sid next-sess false
          :schema $ quote $ Fn TimegrassDb cr/CredentialsPair Number String (-> ApplyOutcome)
        'apply-user-log-out $ %{} 'CodeEntry (:doc "|Clear authenticated user on session.")
          :code $ quote $ defn apply-user-log-out (db sid)
            match
              &map:get (:sessions db) sid
              (:none) (ApplyOutcome :db db :dirty false)
              (:some sess)
                let
                    next-sess $ TimegrassSession :id (:id sess) :user-id None :nickname (:nickname sess) :router (:router sess) :messages $ :messages sess
                  update-sess db sid next-sess false
          :schema $ quote $ Fn TimegrassDb Number (-> ApplyOutcome)
        'apply-user-sign-up $ %{} 'CodeEntry
          :doc "|Register a new TimegrassUser with calcit.std.pure/md5 digest."
          :code $ quote $ defn apply-user-sign-up (db creds sid op-id)
            match
              &map:get (:sessions db) sid
              (:none) (ApplyOutcome :db db :dirty false)
              (:some sess)
                let
                    username $ :username creds
                    password $ :password creds
                  match
                    find-user-by-name (:users db) username
                    (:some _)
                      update-sess db sid
                        add-session-msg sess op-id $ edn/cat $ [] "|Name is taken: " username
                        , false
                    (:none)
                      let
                          new-user $ TimegrassUser :id op-id :name username :nickname (Some username) :avatar None :password
                            Some $ md5 password
                            , :tasks (empty-tasks) :notes $ {}
                          next-sess $ TimegrassSession :id (:id sess) :user-id (Some op-id) :nickname (:nickname sess) :router (:router sess) :messages $ :messages sess
                          next-db $ TimegrassDb :today (:today db) :users
                            assoc (:users db) op-id new-user
                            , :sessions $ assoc (:sessions db) sid next-sess
                        ApplyOutcome :db next-db :dirty true
          :schema $ quote $ Fn TimegrassDb cr/CredentialsPair Number String (-> ApplyOutcome)
        'apply-wire-op $ %{} 'CodeEntry
          :doc "|Apply closed WireOp to TimegrassDb returning ApplyOutcome."
          :code $ quote $ defn apply-wire-op (db op sid op-id op-time)
            match op
              (:today next-today)
                ApplyOutcome :db
                  TimegrassDb :today next-today :users (:users db) :sessions $ :sessions db
                  , :dirty true
              (:session/remove-message mid) (apply-session-remove-message db sid mid)
              (:user/log-in creds) (apply-user-log-in db creds sid op-id)
              (:user/sign-up creds) (apply-user-sign-up db creds sid op-id)
              (:user/log-out) (apply-user-log-out db sid)
              (:router/change r) (apply-router-change db sid r)
              (:task/create-working text)
                update-authed-user db sid $ fn (u)
                  let
                      ts $ :tasks u
                      task $ TaskRecord :id op-id :text text :detail | :pending? false :created-time (Some op-time) :touched-time None :finished-time None :archived-time None
                      next-ts $ UserTasks :working
                        assoc (:working ts) op-id task
                        , :pending (:pending ts) :finished $ :finished ts
                    with-user-tasks u next-ts
              (:task/remove-working tid)
                update-authed-user db sid $ fn (u)
                  let
                      ts $ :tasks u
                      next-ts $ UserTasks :working
                        dissoc (:working ts) tid
                        , :pending (:pending ts) :finished $ :finished ts
                    with-user-tasks u next-ts
              (:task/finish-working tid)
                update-authed-user db sid $ fn (u)
                  let
                      ts $ :tasks u
                    match
                      &map:get (:working ts) tid
                      (:none) u
                      (:some t)
                        let
                            done-t $ TaskRecord :id (:id t) :text (:text t) :detail (:detail t) :pending? (:pending? t) :created-time (:created-time t) :touched-time (:touched-time t) :finished-time (Some op-time) :archived-time $ :archived-time t
                            next-ts $ UserTasks :working
                              dissoc (:working ts) tid
                              , :pending (:pending ts) :finished $ assoc (:finished ts) tid done-t
                          with-user-tasks u next-ts
              (:task/update-working edit)
                update-authed-user db sid $ fn (u)
                  let
                      ts $ :tasks u
                      tid $ :id edit
                    match
                      &map:get (:working ts) tid
                      (:none) u
                      (:some t)
                        let
                            next-t $ TaskRecord :id (:id t) :text (:text edit) :detail (:detail t) :pending? (:pending? t) :created-time (:created-time t) :touched-time (:touched-time t) :finished-time (:finished-time t) :archived-time $ :archived-time t
                            next-ts $ UserTasks :working
                              assoc (:working ts) tid next-t
                              , :pending (:pending ts) :finished $ :finished ts
                          with-user-tasks u next-ts
              (:task/touch-working tid)
                update-authed-user db sid $ fn (u)
                  let
                      ts $ :tasks u
                    match
                      &map:get (:working ts) tid
                      (:none) u
                      (:some t)
                        let
                            next-t $ TaskRecord :id (:id t) :text (:text t) :detail (:detail t) :pending? (:pending? t) :created-time (:created-time t) :touched-time (Some op-time) :finished-time (:finished-time t) :archived-time $ :archived-time t
                            next-ts $ UserTasks :working
                              assoc (:working ts) tid next-t
                              , :pending (:pending ts) :finished $ :finished ts
                          with-user-tasks u next-ts
              (:task/put-back tid)
                update-authed-user db sid $ fn (u)
                  let
                      ts $ :tasks u
                    match
                      &map:get (:finished ts) tid
                      (:none) u
                      (:some t)
                        let
                            next-t $ TaskRecord :id (:id t) :text (:text t) :detail (:detail t) :pending? (:pending? t) :created-time (:created-time t) :touched-time (Some op-time) :finished-time (:finished-time t) :archived-time $ :archived-time t
                            next-ts $ UserTasks :working
                              assoc (:working ts) tid next-t
                              , :pending (:pending ts) :finished $ dissoc (:finished ts) tid
                          with-user-tasks u next-ts
              (:task/pend tid)
                update-authed-user db sid $ fn (u)
                  let
                      ts $ :tasks u
                    match
                      &map:get (:working ts) tid
                      (:none) u
                      (:some t)
                        let
                            next-t $ TaskRecord :id (:id t) :text (:text t) :detail (:detail t) :pending?
                              not $ :pending? t
                              , :created-time (:created-time t) :touched-time (:touched-time t) :finished-time (:finished-time t) :archived-time $ :archived-time t
                            next-ts $ UserTasks :working
                              assoc (:working ts) tid next-t
                              , :pending (:pending ts) :finished $ :finished ts
                          with-user-tasks u next-ts
              (:note/add text)
                update-authed-user db sid $ fn (u)
                  let
                      n $ NoteRecord :id op-id :text text :time op-time :updated-time None
                    TimegrassUser :id (:id u) :name (:name u) :nickname (:nickname u) :avatar (:avatar u) :password (:password u) :tasks (:tasks u) :notes $ assoc (:notes u) op-id n
              (:note/edit edit)
                update-authed-user db sid $ fn (u)
                  let
                      nid $ :id edit
                    match
                      &map:get (:notes u) nid
                      (:none) u
                      (:some n)
                        let
                            next-n $ NoteRecord :id (:id n) :text (:text edit) :time (:time n) :updated-time $ :updated-time n
                          TimegrassUser :id (:id u) :name (:name u) :nickname (:nickname u) :avatar (:avatar u) :password (:password u) :tasks (:tasks u) :notes $ assoc (:notes u) nid next-n
              (:note/remove nid)
                update-authed-user db sid $ fn (u)
                  TimegrassUser :id (:id u) :name (:name u) :nickname (:nickname u) :avatar (:avatar u) :password (:password u) :tasks (:tasks u) :notes $ dissoc (:notes u) nid
          :schema $ quote $ Fn TimegrassDb WireOp Number String Number (-> ApplyOutcome)
          :tests $ [] $ %{} 'TestEntry (:name |sign-up-task-note-and-snapshot-roundtrip)
            :code $ quote $ do
              let
                  db0 $ :db $ apply-connect (empty-db) 1
                  o1 $ apply-wire-op db0
                    WireOp :user/sign-up $ cr/CredentialsPair :username |ada :password |secret
                    , 1 |op-1 1700000000000
                  db1 $ :db o1
                  o2 $ apply-wire-op db1 (WireOp :task/create-working |Ship) 1 |op-2 1700000001000
                  db2 $ :db o2
                  o3 $ apply-wire-op db2 (WireOp :note/add |Note1) 1 |op-3 1700000002000
                  db3 $ :db o3
                  o4 $ apply-wire-op db3 (WireOp :today |2026-12-05) 1 |op-4 1700000003000
                  db4 $ :db o4
                  snap $ fmt-db-snapshot db4
                assert= true $ :dirty o1
                assert= true $ :dirty o2
                assert= true $ :dirty o3
                assert= true $ :dirty o4
                match (parse-db-snapshot snap)
                  (:err msg) (raise msg)
                  (:ok restored)
                    do
                      assert= |2026-12-05 $ :today restored
                      assert= 1 $ &map:count $ :users restored
                      let
                          u $ .unwrap $ &map:get (:users restored) |op-1
                        assert= 1 $ &map:count $ :working (:tasks u)
                        assert= 1 $ &map:count $ :notes u
            :tags $ #{} :wasi-server
        'apply-wire-op-db $ %{} 'CodeEntry
          :doc "|Pure TimegrassDb reducer adapter for cumulo-reel.core/reel-reducer-pure."
          :code $ quote $ defn apply-wire-op-db (db op sid op-id op-time)
            :db $ apply-wire-op db op sid op-id op-time
          :schema $ quote $ Fn TimegrassDb WireOp Number String Number (-> TimegrassDb)
        'civil->days $ %{} 'CodeEntry
          :doc "|Convert proleptic Gregorian (y, m, d) to days since 1970-01-01."
          :code $ quote $ defn civil->days (y m d)
            let
                adj-y $ if (&<= m 2) (&- y 1) y
                era $ floor $ &/ adj-y 400
                yoe $ &- adj-y $ &* era 400
                adj-m $ &+ m $ if (&> m 2) -3 9
                doy $ &-
                  &+
                    floor $ &/
                      &+ (&* 153 adj-m) 2
                      , 5
                    , d
                  , 1
                doe $ &-
                  &+ (&* yoe 365)
                    &+
                      floor $ &/ yoe 4
                      , doy
                  floor $ &/ yoe 100
              &-
                &+ (&* era 146097) doe
                , 719468
          :schema $ quote $ Fn Number Number Number (-> Number)
        'client-twig-view->twig-val $ %{} 'CodeEntry
          :code $ quote $ defn client-twig-view->twig-val (view)
            let
                base-entries $ []
                  diff/twig-field :logged-in? $ diff/bool->twig-val $ :logged-in? view
                  diff/twig-field :session $ .to-twig-val $ :session view
                  diff/twig-field :reel-length $ diff/num->twig-val $ :reel-length view
                  diff/twig-field :router $ :router view
              match (:user view)
                (:none) (diff/twig-fields base-entries)
                (:some u)
                  diff/twig-fields $ -> base-entries
                    append $ diff/twig-field :user $ .to-twig-val u
                    append $ diff/twig-field :count $ diff/twig-opt-num (:count view)
                    append $ diff/twig-field :color $ diff/twig-opt-str (:color view)
                    append $ diff/twig-field :today $ diff/twig-opt-str (:today view)
          :schema $ quote $ Fn ClientTwigView (-> diff/TwigVal)
        'empty-db $ %{} 'CodeEntry (:doc "|Construct empty TimegrassDb.")
          :code $ quote $ defn empty-db ()
            TimegrassDb :today | :users ({}) :sessions $ {}
          :schema $ quote $ Fn (-> TimegrassDb)
        'empty-session $ %{} 'CodeEntry (:doc "|Construct initial TimegrassSession.")
          :code $ quote $ defn empty-session (sid)
            TimegrassSession :id sid :user-id None :nickname None :router (TimegrassRoute :home) :messages $ {}
          :schema $ quote $ Fn Number (-> TimegrassSession)
        'empty-tasks $ %{} 'CodeEntry (:doc "|Construct empty UserTasks buckets.")
          :code $ quote $ defn empty-tasks ()
            UserTasks :working ({}) :pending ({}) :finished $ {}
          :schema $ quote $ Fn (-> UserTasks)
        'find-user-by-name $ %{} 'CodeEntry (:doc "|Find TimegrassUser matching username.")
          :code $ quote $ defn find-user-by-name (users username)
            &map:fold-kv users None $ fn (acc _k u)
              match acc
                (:some _) acc
                (:none)
                  if
                    &= (:name u) username
                    Some u
                    , None
          :schema $ quote $ Fn (Map String TimegrassUser) String
            -> $ Option TimegrassUser
        'fmt-db-snapshot $ %{} 'CodeEntry
          :doc "|Format TimegrassDb into storage.cirru plain {} Cirru EDN."
          :code $ quote $ defn fmt-db-snapshot (db)
            let
                users-entries $ &map:fold-kv (:users db) ([])
                  fn (acc k u)
                    append acc $ edn/cat $ [] "|(" (edn/fmt-str k) "| " (fmt-user-record u) "|)"
              edn/fmt-map-entries $ []
                edn/cat $ [] "|(:today "
                  edn/fmt-str $ :today db
                  , "|)"
                edn/cat $ [] "|(:users " (fmt-nested-map users-entries) "|)"
                , "|(:sessions ({}))"
          :schema $ quote $ Fn TimegrassDb (-> String)
        'fmt-nested-map $ %{} 'CodeEntry
          :doc "|Format nested Cirru EDN map entries with outer parentheses."
          :code $ quote $ defn fmt-nested-map (entries)
            if
              &= (&list:count entries) 0
              , "|({})" $ edn/cat $ [] "|({} " (diff/join-spaces entries) "|)"
          :schema $ quote $ Fn (List String) (-> String)
        'fmt-note $ %{} 'CodeEntry
          :doc "|Format NoteRecord as nested plain {} Cirru EDN map."
          :code $ quote $ defn fmt-note (n)
            let
                base $ []
                  edn/cat $ [] "|(:id "
                    edn/fmt-str $ :id n
                    , "|)"
                  edn/cat $ [] "|(:text "
                    edn/fmt-str $ :text n
                    , "|)"
                  edn/cat $ [] "|(:time "
                    edn/fmt-num $ :time n
                    , "|)"
              fmt-nested-map $ append-opt-num-entry base |updated-time $ :updated-time n
          :schema $ quote $ Fn NoteRecord (-> String)
        'fmt-notes-map $ %{} 'CodeEntry
          :doc "|Format Map String NoteRecord as nested plain {} Cirru EDN map."
          :code $ quote $ defn fmt-notes-map (m)
            fmt-nested-map $ &map:fold-kv m ([])
              fn (acc k n)
                append acc $ edn/cat $ [] "|(" (edn/fmt-str k) "| " (fmt-note n) "|)"
          :schema $ quote $ Fn (Map String NoteRecord) (-> String)
        'fmt-task $ %{} 'CodeEntry
          :doc "|Format TaskRecord as nested plain {} Cirru EDN map."
          :code $ quote $ defn fmt-task (t)
            let
                base $ []
                  edn/cat $ [] "|(:id "
                    edn/fmt-str $ :id t
                    , "|)"
                  edn/cat $ [] "|(:text "
                    edn/fmt-str $ :text t
                    , "|)"
                  edn/cat $ [] "|(:detail "
                    edn/fmt-str $ :detail t
                    , "|)"
                  edn/cat $ [] "|(:pending? "
                    edn/fmt-bool $ :pending? t
                    , "|)"
                with-ct $ append-opt-num-entry base |created-time $ :created-time t
                with-tt $ append-opt-num-entry with-ct |touched-time $ :touched-time t
                with-ft $ append-opt-num-entry with-tt |finished-time $ :finished-time t
                with-at $ append-opt-num-entry with-ft |archived-time $ :archived-time t
              fmt-nested-map with-at
          :schema $ quote $ Fn TaskRecord (-> String)
        'fmt-tasks-map $ %{} 'CodeEntry
          :doc "|Format Map String TaskRecord as nested plain {} Cirru EDN map."
          :code $ quote $ defn fmt-tasks-map (m)
            fmt-nested-map $ &map:fold-kv m ([])
              fn (acc k t)
                append acc $ edn/cat $ [] "|(" (edn/fmt-str k) "| " (fmt-task t) "|)"
          :schema $ quote $ Fn (Map String TaskRecord) (-> String)
        'fmt-user-record $ %{} 'CodeEntry
          :doc "|Format TimegrassUser as nested plain {} Cirru EDN map."
          :code $ quote $ defn fmt-user-record (u)
            let
                base $ []
                  edn/cat $ [] "|(:id "
                    edn/fmt-str $ :id u
                    , "|)"
                  edn/cat $ [] "|(:name "
                    edn/fmt-str $ :name u
                    , "|)"
                  edn/cat $ [] "|(:notes "
                    fmt-notes-map $ :notes u
                    , "|)"
                  edn/cat $ [] "|(:tasks "
                    fmt-user-tasks $ :tasks u
                    , "|)"
                with-nn $ append-opt-str-entry base |nickname $ :nickname u
                with-av $ append-opt-str-entry with-nn |avatar $ :avatar u
                with-pw $ append-opt-str-entry with-av |password $ :password u
              fmt-nested-map with-pw
          :schema $ quote $ Fn TimegrassUser (-> String)
        'fmt-user-tasks $ %{} 'CodeEntry
          :doc "|Format UserTasks buckets as nested plain {} Cirru EDN map."
          :code $ quote $ defn fmt-user-tasks (tasks)
            fmt-nested-map $ []
              edn/cat $ [] "|(:working "
                fmt-tasks-map $ :working tasks
                , "|)"
              edn/cat $ [] "|(:pending "
                fmt-tasks-map $ :pending tasks
                , "|)"
              edn/cat $ [] "|(:finished "
                fmt-tasks-map $ :finished tasks
                , "|)"
          :schema $ quote $ Fn UserTasks (-> String)
        'format-patch-frame $ %{} 'CodeEntry (:doc "|Format Timegrass ServerMessage :patch frame.")
          :code $ quote $ defn format-patch-frame (base-rev rev changes)
            edn/cat $ [] "|:: :patch " (edn/fmt-num base-rev) "| " (edn/fmt-num rev) "| $ [] " $ diff/join-spaces
              diff/fmt-change-list changes 0 (&list:count changes) ([])
          :schema $ quote $ Fn Number Number (List diff/TwigChange) (-> String)
        'format-snapshot-frame $ %{} 'CodeEntry (:doc "|Format Timegrass ServerMessage :snapshot frame.")
          :code $ quote $ defn format-snapshot-frame (rev view)
            edn/cat $ [] "|:: :snapshot " (edn/fmt-num rev) "| " $ diff/fmt-twig-val view
          :schema $ quote $ Fn Number diff/TwigVal (-> String)
        'ms->year-month $ %{} 'CodeEntry
          :doc "|Extract UTC Gregorian year and 1-based month from epoch milliseconds."
          :code $ quote $ defn ms->year-month (ms)
            let
                days $ floor $ &/ ms 86400000
                z $ &+ days 719468
                era $ floor $ &/ z 146097
                doe $ &- z $ &* era 146097
                yoe $ floor $ &/
                  &+
                    &-
                      &- doe $ floor $ &/ doe 1460
                      floor $ &/ doe 146096
                    floor $ &/ doe 36524
                  , 365
                y $ &+ yoe $ &* era 400
                doy $ &- doe $ &-
                  &+ (&* 365 yoe)
                    floor $ &/ yoe 4
                  floor $ &/ yoe 100
                mp $ floor $ &/
                  &+ (&* 5 doy) 2
                  , 153
                m $ &+ mp $ if (&< mp 10) 3 -9
                year $ &+ y $ if (&<= m 2) 1 0
              YearMonth :year year :month m
          :schema $ quote $ Fn Number (-> YearMonth)
        'opt-num-field $ %{} 'CodeEntry
          :doc "|Decode optional nullable Number field from EdnNode :map."
          :code $ quote $ defn opt-num-field (doc map-idx key-tag)
            match (edn/map-get-tag doc map-idx key-tag)
              (:none) (Result :ok None)
              (:some v-idx)
                match (edn/node-at doc v-idx)
                  (:nil) (Result :ok None)
                  _ $ match (edn/as-number doc v-idx)
                    (:err msg) (Result :err msg)
                    (:ok n)
                      Result :ok $ Some n
          :schema $ quote $ Fn edn/EdnDoc Number String
            -> $ Result (Option Number) String
        'opt-str-field $ %{} 'CodeEntry
          :doc "|Decode optional nullable String field from EdnNode :map."
          :code $ quote $ defn opt-str-field (doc map-idx key-tag)
            match (edn/map-get-tag doc map-idx key-tag)
              (:none) (Result :ok None)
              (:some v-idx) (edn/as-opt-string doc v-idx)
          :schema $ quote $ Fn edn/EdnDoc Number String
            -> $ Result (Option String) String
        'parse-client-msg $ %{} 'CodeEntry
          :doc "|Parse incoming ws-edn client frame into closed ClientMsg."
          :code $ quote $ defn parse-client-msg (payload)
            match (edn/parse-cirru-edn-doc payload)
              (:err msg) (Result :err msg)
              (:ok doc)
                let
                    root $ :root doc
                  match (edn/as-tuple doc root)
                    (:err msg) (Result :err msg)
                    (:ok items)
                      if
                        &= (&list:count items) 0
                        Result :err "|Empty client message tuple"
                        match
                          edn/as-tag doc $ &list:nth items 0
                          (:err msg) (Result :err msg)
                          (:ok tag-name)
                            let
                                has-arg? $ &> (&list:count items) 1
                                arg-idx $ if has-arg? (&list:nth items 1) 0
                              cond
                                  = tag-name |sync/active
                                  if (not has-arg?) (Result :err "|Missing sync/active revision")
                                    match (edn/as-number doc arg-idx)
                                      (:err msg) (Result :err msg)
                                      (:ok rev)
                                        Result :ok $ ClientMsg :sync/active rev
                                (= tag-name |sync/heartbeat)
                                  if (not has-arg?) (Result :err "|Missing sync/heartbeat revision")
                                    match (edn/as-number doc arg-idx)
                                      (:err msg) (Result :err msg)
                                      (:ok rev)
                                        Result :ok $ ClientMsg :sync/heartbeat rev
                                (= tag-name |sync/idle)
                                  if (not has-arg?) (Result :err "|Missing sync/idle revision")
                                    match (edn/as-number doc arg-idx)
                                      (:err msg) (Result :err msg)
                                      (:ok rev)
                                        Result :ok $ ClientMsg :sync/idle rev
                                (= tag-name |sync/resume)
                                  if (not has-arg?) (Result :err "|Missing sync/resume revision")
                                    match (edn/as-number doc arg-idx)
                                      (:err msg) (Result :err msg)
                                      (:ok rev)
                                        Result :ok $ ClientMsg :sync/resume rev
                                (= tag-name |sync/ack)
                                  if (not has-arg?) (Result :err "|Missing sync/ack revision")
                                    match (edn/as-number doc arg-idx)
                                      (:err msg) (Result :err msg)
                                      (:ok rev)
                                        Result :ok $ ClientMsg :sync/ack rev
                                (= tag-name |dispatch)
                                  if (not has-arg?) (Result :err "|Missing :dispatch operation")
                                    match (parse-wire-op-tuple doc arg-idx)
                                      (:err msg) (Result :err msg)
                                      (:ok rop)
                                        Result :ok $ ClientMsg :dispatch rop
                                (= tag-name |effect/ping)
                                  Result :ok $ ClientMsg :ping
                                true $ match (parse-wire-op-tuple doc root)
                                  (:err msg) (Result :err msg)
                                  (:ok rop)
                                    Result :ok $ ClientMsg :dispatch rop
          :schema $ quote $ Fn String
            -> $ Result ClientMsg String
          :tests $ [] $ %{} 'TestEntry (:name |parse-timegrass-client-envelopes)
            :code $ quote $ do
              assert=
                Result :ok $ ClientMsg :sync/ack 3
                parse-client-msg "|:: :sync/ack 3"
              assert=
                Result :ok $ ClientMsg :sync/heartbeat 5
                parse-client-msg "|:: :sync/heartbeat 5"
              assert=
                Result :ok $ ClientMsg :dispatch $ reel/ReelOp :domain (WireOp :task/create-working |Ship)
                parse-client-msg "|:: :dispatch $ :: :task/create-working |Ship"
              assert=
                Result :ok $ ClientMsg :dispatch $ reel/ReelOp :domain
                  WireOp :user/sign-up $ cr/CredentialsPair :username |ada :password |pw
                parse-client-msg "|:: :dispatch $ :: :user/sign-up $ [] |ada |pw"
              assert= (Result :err "|Unknown op: :weird/op") (parse-client-msg "|:: :dispatch $ :: :weird/op")
            :tags $ #{} :wasi-server
        'parse-credentials-pair $ %{} 'CodeEntry (:doc "|Decode [username password] pair.")
          :code $ quote $ defn parse-credentials-pair (doc idx)
            match (edn/as-vec doc idx)
              (:err msg) (Result :err msg)
              (:ok items)
                if
                  &< (&list:count items) 2
                  Result :err "|Expected [username password]"
                  match
                    edn/as-string doc $ &list:nth items 0
                    (:err msg) (Result :err msg)
                    (:ok username)
                      match
                        edn/as-string doc $ &list:nth items 1
                        (:err msg) (Result :err msg)
                        (:ok password)
                          Result :ok $ cr/CredentialsPair :username username :password password
          :schema $ quote $ Fn edn/EdnDoc Number
            -> $ Result cr/CredentialsPair String
        'parse-db-snapshot $ %{} 'CodeEntry
          :doc "|Parse storage.cirru Cirru EDN into closed TimegrassDb."
          :code $ quote $ defn parse-db-snapshot (edn-text)
            if (&= edn-text |)
              Result :ok $ empty-db
              match (edn/parse-cirru-edn-doc edn-text)
                (:err msg) (Result :err msg)
                (:ok doc)
                  let
                      root $ :root doc
                      today-res $ match (opt-str-field doc root |today)
                        (:err msg) (Result :err msg)
                        (:ok t?)
                          Result :ok $ .unwrap-or t? |
                      users-res $ match (edn/map-get-tag doc root |users)
                        (:none)
                          Result :ok $ {}
                        (:some u-idx)
                          match (edn/map-pairs doc u-idx)
                            (:err msg) (Result :err msg)
                            (:ok pairs)
                              parse-users-loop doc pairs 0 (&list:count pairs) ({})
                    match today-res
                      (:err msg) (Result :err msg)
                      (:ok today)
                        match users-res
                          (:err msg) (Result :err msg)
                          (:ok users)
                            Result :ok $ TimegrassDb :today today :users users :sessions $ {}
          :schema $ quote $ Fn String
            -> $ Result TimegrassDb String
        'parse-int-slice $ %{} 'CodeEntry (:doc "|Parse fixed-width integer substring safely.")
          :code $ quote $ defn parse-int-slice (s start len fallback)
            if
              &< (&str:count s) (&+ start len)
              , fallback $ match
                parse-float $ &str:slice s start $ &+ start len
                (:ok n) (floor n)
                (:err _) fallback
          :schema $ quote $ Fn String Number Number Number (-> Number)
        'parse-iso-ms $ %{} 'CodeEntry
          :doc "|Parse ISO date/timestamp string into UTC epoch milliseconds without host date FFI."
          :code $ quote $ defn parse-iso-ms (s)
            let
                y $ parse-int-slice s 0 4 1970
                m $ parse-int-slice s 5 2 1
                d $ parse-int-slice s 8 2 1
                hh $ parse-int-slice s 11 2 0
                mm $ parse-int-slice s 14 2 0
                ss $ parse-int-slice s 17 2 0
                tz-ms $ parse-tz-offset-ms s
                days $ civil->days y m d
                sec-ms $ &*
                  &+ (&* hh 3600)
                    &+ (&* mm 60) ss
                  , 1000
              &-
                &+ (&* days 86400000) sec-ms
                , tz-ms
          :schema $ quote $ Fn String (-> Number)
        'parse-note-record $ %{} 'CodeEntry (:doc "|Decode persisted NoteRecord.")
          :code $ quote $ defn parse-note-record (doc idx fallback-id)
            match (req-str-field doc idx |text |note)
              (:err msg) (Result :err msg)
              (:ok text)
                match (req-num-field doc idx |time |note)
                  (:err msg) (Result :err msg)
                  (:ok t)
                    let
                        id-res $ match (opt-str-field doc idx |id)
                          (:err msg) (Result :err msg)
                          (:ok opt-id)
                            Result :ok $ .unwrap-or opt-id fallback-id
                      match id-res
                        (:err msg) (Result :err msg)
                        (:ok nid)
                          match (opt-num-field doc idx |updated-time)
                            (:err msg) (Result :err msg)
                            (:ok ut?)
                              Result :ok $ NoteRecord :id nid :text text :time t :updated-time ut?
          :schema $ quote $ Fn edn/EdnDoc Number String
            -> $ Result NoteRecord String
        'parse-notes-loop $ %{} 'CodeEntry (:doc "|Decode Map String NoteRecord recursively.")
          :code $ quote $ defn parse-notes-loop (doc pairs pos n acc)
            if (&>= pos n) (Result :ok acc)
              let
                  p $ &list:nth pairs pos
                match
                  edn/as-string doc $ :key p
                  (:err msg) (Result :err msg)
                  (:ok k)
                    match
                      parse-note-record doc (:val p) k
                      (:err msg) (Result :err msg)
                      (:ok rec)
                        parse-notes-loop doc pairs (&+ pos 1) n $ assoc acc k rec
          :schema $ quote $ Fn edn/EdnDoc (List edn/EdnMapPair) Number Number (Map String NoteRecord)
            -> $ Result (Map String NoteRecord) String
        'parse-notes-map $ %{} 'CodeEntry (:doc "|Decode user :notes map.")
          :code $ quote $ defn parse-notes-map (doc user-idx)
            match (edn/map-get-tag doc user-idx |notes)
              (:none)
                Result :ok $ {}
              (:some n-idx)
                match (edn/node-at doc n-idx)
                  (:nil)
                    Result :ok $ {}
                  _ $ match (edn/map-pairs doc n-idx)
                    (:err msg) (Result :err msg)
                    (:ok pairs)
                      parse-notes-loop doc pairs 0 (&list:count pairs) ({})
          :schema $ quote $ Fn edn/EdnDoc Number
            -> $ Result (Map String NoteRecord) String
        'parse-remove-message-id $ %{} 'CodeEntry (:doc "|Decode message id from String or {:id String}.")
          :code $ quote $ defn parse-remove-message-id (doc idx)
            match (edn/node-at doc idx)
              (:string s) (Result :ok s)
              (:map _) (req-str-field doc idx |id |session/remove-message)
              _ $ Result :err "|Expected message id string or map"
          :schema $ quote $ Fn edn/EdnDoc Number
            -> $ Result String String
        'parse-route $ %{} 'CodeEntry (:doc "|Decode TimegrassRoute from tuple or legacy map.")
          :code $ quote $ defn parse-route (doc idx)
            let
                node $ edn/node-at doc idx
              match node
                (:tuple items)
                  if
                    &= (&list:count items) 0
                    Result :err "|Empty route tuple"
                    match
                      edn/as-tag doc $ &list:nth items 0
                      (:err msg) (Result :err msg)
                      (:ok rname)
                        cond
                            = rname |home
                            Result :ok $ TimegrassRoute :home
                          (= rname |profile)
                            Result :ok $ TimegrassRoute :profile
                          (= rname |history)
                            if
                              &< (&list:count items) 2
                              Result :err "|Expected history route data"
                              let
                                  d-idx $ &list:nth items 1
                                match (req-num-field doc d-idx |year |history-route)
                                  (:err msg) (Result :err msg)
                                  (:ok y)
                                    match (req-num-field doc d-idx |week |history-route)
                                      (:err msg) (Result :err msg)
                                      (:ok w)
                                        match (req-str-field doc d-idx |start |history-route)
                                          (:err msg) (Result :err msg)
                                          (:ok s)
                                            match (req-str-field doc d-idx |end |history-route)
                                              (:err msg) (Result :err msg)
                                              (:ok e)
                                                let
                                                    hr $ HistoryRoute :year y :week w :start s :end e
                                                  Result :ok $ TimegrassRoute :history hr
                          (= rname |notes)
                            if
                              &< (&list:count items) 2
                              Result :err "|Expected notes route data"
                              let
                                  d-idx $ &list:nth items 1
                                match (req-num-field doc d-idx |year |notes-route)
                                  (:err msg) (Result :err msg)
                                  (:ok y)
                                    match (req-num-field doc d-idx |month |notes-route)
                                      (:err msg) (Result :err msg)
                                      (:ok m)
                                        Result :ok $ TimegrassRoute :notes $ NotesRoute :year y :month m
                          true $ Result :err $ edn/cat ([] "|Unknown route tag :" rname)
                (:map _)
                  match (edn/map-get-tag doc idx |name)
                    (:none)
                      Result :ok $ TimegrassRoute :home
                    (:some n-idx)
                      match (edn/as-tag doc n-idx)
                        (:err msg) (Result :err msg)
                        (:ok rname)
                          cond
                              = rname |home
                              Result :ok $ TimegrassRoute :home
                            (= rname |profile)
                              Result :ok $ TimegrassRoute :profile
                            (= rname |history)
                              match (edn/map-get-tag doc idx |data)
                                (:none) (Result :err "|Missing history :data")
                                (:some d-idx)
                                  match (req-num-field doc d-idx |year |history-route)
                                    (:err msg) (Result :err msg)
                                    (:ok y)
                                      match (req-num-field doc d-idx |week |history-route)
                                        (:err msg) (Result :err msg)
                                        (:ok w)
                                          match (req-str-field doc d-idx |start |history-route)
                                            (:err msg) (Result :err msg)
                                            (:ok s)
                                              match (req-str-field doc d-idx |end |history-route)
                                                (:err msg) (Result :err msg)
                                                (:ok e)
                                                  let
                                                      hr $ HistoryRoute :year y :week w :start s :end e
                                                    Result :ok $ TimegrassRoute :history hr
                            (= rname |notes)
                              match (edn/map-get-tag doc idx |data)
                                (:none) (Result :err "|Missing notes :data")
                                (:some d-idx)
                                  match (req-num-field doc d-idx |year |notes-route)
                                    (:err msg) (Result :err msg)
                                    (:ok y)
                                      match (req-num-field doc d-idx |month |notes-route)
                                        (:err msg) (Result :err msg)
                                        (:ok m)
                                          Result :ok $ TimegrassRoute :notes $ NotesRoute :year y :month m
                            true $ Result :err $ edn/cat ([] "|Unknown route tag :" rname)
                _ $ Result :err "|Expected route tuple or map"
          :schema $ quote $ Fn edn/EdnDoc Number
            -> $ Result TimegrassRoute String
        'parse-task-bucket $ %{} 'CodeEntry (:doc "|Decode one task bucket map from :tasks.")
          :code $ quote $ defn parse-task-bucket (doc parent-idx key-tag)
            match (edn/map-get-tag doc parent-idx key-tag)
              (:none)
                Result :ok $ {}
              (:some b-idx)
                match (edn/node-at doc b-idx)
                  (:nil)
                    Result :ok $ {}
                  _ $ match (edn/map-pairs doc b-idx)
                    (:err msg) (Result :err msg)
                    (:ok pairs)
                      parse-tasks-loop doc pairs 0 (&list:count pairs) ({})
          :schema $ quote $ Fn edn/EdnDoc Number String
            -> $ Result (Map String TaskRecord) String
        'parse-task-record $ %{} 'CodeEntry (:doc "|Decode persisted TaskRecord.")
          :code $ quote $ defn parse-task-record (doc idx fallback-id)
            match (req-str-field doc idx |text |task)
              (:err msg) (Result :err msg)
              (:ok text)
                let
                    id-res $ match (opt-str-field doc idx |id)
                      (:err msg) (Result :err msg)
                      (:ok opt-id)
                        Result :ok $ .unwrap-or opt-id fallback-id
                    detail-res $ match (opt-str-field doc idx |detail)
                      (:err msg) (Result :err msg)
                      (:ok opt-d)
                        Result :ok $ .unwrap-or opt-d |
                    pending? $ match (edn/map-get-tag doc idx |pending?)
                      (:none) false
                      (:some p-idx)
                        match (edn/as-bool doc p-idx)
                          (:ok b) b
                          (:err _) false
                  match id-res
                    (:err msg) (Result :err msg)
                    (:ok tid)
                      match detail-res
                        (:err msg) (Result :err msg)
                        (:ok detail)
                          match (opt-num-field doc idx |created-time)
                            (:err msg) (Result :err msg)
                            (:ok ct?)
                              match (opt-num-field doc idx |touched-time)
                                (:err msg) (Result :err msg)
                                (:ok tt?)
                                  match (opt-num-field doc idx |finished-time)
                                    (:err msg) (Result :err msg)
                                    (:ok ft?)
                                      match (opt-num-field doc idx |archived-time)
                                        (:err msg) (Result :err msg)
                                        (:ok at?)
                                          Result :ok $ TaskRecord :id tid :text text :detail detail :pending? pending? :created-time ct? :touched-time tt? :finished-time ft? :archived-time at?
          :schema $ quote $ Fn edn/EdnDoc Number String
            -> $ Result TaskRecord String
        'parse-tasks-loop $ %{} 'CodeEntry (:doc "|Decode Map String TaskRecord recursively.")
          :code $ quote $ defn parse-tasks-loop (doc pairs pos n acc)
            if (&>= pos n) (Result :ok acc)
              let
                  p $ &list:nth pairs pos
                match
                  edn/as-string doc $ :key p
                  (:err msg) (Result :err msg)
                  (:ok k)
                    match
                      parse-task-record doc (:val p) k
                      (:err msg) (Result :err msg)
                      (:ok rec)
                        parse-tasks-loop doc pairs (&+ pos 1) n $ assoc acc k rec
          :schema $ quote $ Fn edn/EdnDoc (List edn/EdnMapPair) Number Number (Map String TaskRecord)
            -> $ Result (Map String TaskRecord) String
        'parse-text-edit $ %{} 'CodeEntry (:doc "|Decode {:id String :text String} edit payload.")
          :code $ quote $ defn parse-text-edit (doc idx label)
            match (req-str-field doc idx |id label)
              (:err msg) (Result :err msg)
              (:ok id-val)
                match (req-str-field doc idx |text label)
                  (:err msg) (Result :err msg)
                  (:ok txt)
                    Result :ok $ TaskEdit :id id-val :text txt
          :schema $ quote $ Fn edn/EdnDoc Number String
            -> $ Result TaskEdit String
        'parse-tz-offset-ms $ %{} 'CodeEntry
          :doc "|Parse trailing timezone offset (+HH:MM / -HH:MM) into milliseconds."
          :code $ quote $ defn parse-tz-offset-ms (s)
            let
                n $ &str:count s
                idx-plus $ &str:find-index s |+
                idx-minus $ if (&> n 10)
                  &str:find-index (&str:slice s 10 n) |-
                  , -1
                sign $ cond
                    &>= idx-plus 0
                    , 1
                  (&>= idx-minus 0) -1
                  true 0
                off-start $ cond
                    &>= idx-plus 0
                    &+ idx-plus 1
                  (&>= idx-minus 0)
                    &+ 10 $ &+ idx-minus 1
                  true -1
              if
                or (&= sign 0) (&< off-start 0)
                , 0 $ let
                    hh $ parse-int-slice s off-start 2 0
                    colon-pos $ &+ off-start 2
                    has-colon? $ if (&< colon-pos n)
                      match (&str:nth s colon-pos)
                        (:some ch) (&= ch |:)
                        (:none) false
                      , false
                    mm $ if has-colon?
                      parse-int-slice s (&+ colon-pos 1) 2 0
                      parse-int-slice s colon-pos 2 0
                  &* sign $ &*
                    &+ (&* hh 60) mm
                    , 60000
          :schema $ quote $ Fn String (-> Number)
        'parse-user-record $ %{} 'CodeEntry (:doc "|Decode persisted TimegrassUser.")
          :code $ quote $ defn parse-user-record (doc idx fallback-id)
            match (req-str-field doc idx |name |user)
              (:err msg) (Result :err msg)
              (:ok uname)
                let
                    uid-res $ match (opt-str-field doc idx |id)
                      (:err msg) (Result :err msg)
                      (:ok opt-id)
                        Result :ok $ .unwrap-or opt-id fallback-id
                  match uid-res
                    (:err msg) (Result :err msg)
                    (:ok uid)
                      match (opt-str-field doc idx |nickname)
                        (:err msg) (Result :err msg)
                        (:ok nickname?)
                          match (opt-str-field doc idx |avatar)
                            (:err msg) (Result :err msg)
                            (:ok avatar?)
                              match (opt-str-field doc idx |password)
                                (:err msg) (Result :err msg)
                                (:ok password?)
                                  match (parse-user-tasks doc idx)
                                    (:err msg) (Result :err msg)
                                    (:ok tasks)
                                      match (parse-notes-map doc idx)
                                        (:err msg) (Result :err msg)
                                        (:ok notes)
                                          Result :ok $ TimegrassUser :id uid :name uname :nickname nickname? :avatar avatar? :password password? :tasks tasks :notes notes
          :schema $ quote $ Fn edn/EdnDoc Number String
            -> $ Result TimegrassUser String
        'parse-user-tasks $ %{} 'CodeEntry (:doc "|Decode UserTasks from persisted user map.")
          :code $ quote $ defn parse-user-tasks (doc user-idx)
            match (edn/map-get-tag doc user-idx |tasks)
              (:none)
                Result :ok $ empty-tasks
              (:some t-idx)
                match (edn/node-at doc t-idx)
                  (:nil)
                    Result :ok $ empty-tasks
                  _ $ match (parse-task-bucket doc t-idx |working)
                    (:err msg) (Result :err msg)
                    (:ok w)
                      match (parse-task-bucket doc t-idx |pending)
                        (:err msg) (Result :err msg)
                        (:ok p)
                          match (parse-task-bucket doc t-idx |finished)
                            (:err msg) (Result :err msg)
                            (:ok f)
                              Result :ok $ UserTasks :working w :pending p :finished f
          :schema $ quote $ Fn edn/EdnDoc Number
            -> $ Result UserTasks String
        'parse-users-loop $ %{} 'CodeEntry (:doc "|Decode Map String TimegrassUser recursively.")
          :code $ quote $ defn parse-users-loop (doc pairs pos n acc)
            if (&>= pos n) (Result :ok acc)
              let
                  p $ &list:nth pairs pos
                match
                  edn/as-string doc $ :key p
                  (:err msg) (Result :err msg)
                  (:ok k)
                    match
                      parse-user-record doc (:val p) k
                      (:err msg) (Result :err msg)
                      (:ok u)
                        parse-users-loop doc pairs (&+ pos 1) n $ assoc acc k u
          :schema $ quote $ Fn edn/EdnDoc (List edn/EdnMapPair) Number Number (Map String TimegrassUser)
            -> $ Result (Map String TimegrassUser) String
        'parse-wire-op-tuple $ %{} 'CodeEntry
          :doc "|Decode inner Timegrass Op tuple into cumulo-reel.core/ReelOp WireOp."
          :code $ quote $ defn parse-wire-op-tuple (doc op-idx)
            match (edn/as-tuple doc op-idx)
              (:err msg) (Result :err msg)
              (:ok items)
                if
                  &= (&list:count items) 0
                  Result :err "|Empty op tuple"
                  match
                    edn/as-tag doc $ &list:nth items 0
                    (:err msg) (Result :err msg)
                    (:ok op-name)
                      let
                          has-arg? $ &> (&list:count items) 1
                          arg-idx $ if has-arg? (&list:nth items 1) 0
                        cond
                            = op-name |today
                            if (not has-arg?) (Result :err "|Missing today payload")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok s)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :today s
                          (= op-name |session/remove-message)
                            if (not has-arg?) (Result :err "|Missing message id")
                              match (parse-remove-message-id doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok mid)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :session/remove-message mid
                          (= op-name |user/log-in)
                            if (not has-arg?) (Result :err "|Missing credentials")
                              match (parse-credentials-pair doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok c)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :user/log-in c
                          (= op-name |user/sign-up)
                            if (not has-arg?) (Result :err "|Missing credentials")
                              match (parse-credentials-pair doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok c)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :user/sign-up c
                          (= op-name |user/log-out)
                            Result :ok $ reel/ReelOp :domain $ WireOp :user/log-out
                          (= op-name |router/change)
                            if (not has-arg?) (Result :err "|Missing router payload")
                              match (parse-route doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok r)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :router/change r
                          (= op-name |task/create-working)
                            if (not has-arg?) (Result :err "|Missing task text")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok t)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :task/create-working t
                          (= op-name |task/remove-working)
                            if (not has-arg?) (Result :err "|Missing task id")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok tid)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :task/remove-working tid
                          (= op-name |task/finish-working)
                            if (not has-arg?) (Result :err "|Missing task id")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok tid)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :task/finish-working tid
                          (= op-name |task/update-working)
                            if (not has-arg?) (Result :err "|Missing task edit")
                              match (parse-text-edit doc arg-idx |task/update-working)
                                (:err msg) (Result :err msg)
                                (:ok edit)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :task/update-working edit
                          (= op-name |task/touch-working)
                            if (not has-arg?) (Result :err "|Missing task id")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok tid)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :task/touch-working tid
                          (= op-name |task/put-back)
                            if (not has-arg?) (Result :err "|Missing task id")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok tid)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :task/put-back tid
                          (= op-name |task/pend)
                            if (not has-arg?) (Result :err "|Missing task id")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok tid)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :task/pend tid
                          (= op-name |note/add)
                            if (not has-arg?) (Result :err "|Missing note text")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok txt)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :note/add txt
                          (= op-name |note/edit)
                            if (not has-arg?) (Result :err "|Missing note edit")
                              match (parse-text-edit doc arg-idx |note/edit)
                                (:err msg) (Result :err msg)
                                (:ok edit)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :note/edit
                                    NoteEdit :id (:id edit) :text $ :text edit
                          (= op-name |note/remove)
                            if (not has-arg?) (Result :err "|Missing note id")
                              match (edn/as-string doc arg-idx)
                                (:err msg) (Result :err msg)
                                (:ok nid)
                                  Result :ok $ reel/ReelOp :domain $ WireOp :note/remove nid
                          (= op-name |reel/reset)
                            Result :ok $ reel/ReelOp :reset
                          (= op-name |reel/merge)
                            Result :ok $ reel/ReelOp :merge
                          true $ Result :err $ edn/cat ([] "|Unknown op: :" op-name)
          :schema $ quote $ Fn edn/EdnDoc Number
            -> $ Result (reel/ReelOp WireOp) String
        'project-client-twig $ %{} 'CodeEntry
          :doc "|Project closed TwigVal view matching app.twig.container/twig-container."
          :code $ quote $ defn project-client-twig (db sess rlen now-ms)
            let
                view $ match (:user-id sess)
                  (:none)
                    let
                        sess-route-twig $ .to-twig-val $ :router sess
                      ClientTwigView :logged-in? false :session sess :reel-length rlen :user None :router sess-route-twig :count None :color None :today None
                  (:some uid)
                    let
                        fallback-user $ TimegrassUser :id uid :name | :nickname None :avatar None :password None :tasks (empty-tasks) :notes $ {}
                        user $ .unwrap-or
                          &map:get (:users db) uid
                          , fallback-user
                        authed-route-twig $ twig-authed-router db sess user
                        sess-count $ &map:count $ :sessions db
                        color-hex $ hex-color-from-seed now-ms
                      ClientTwigView :logged-in? true :session sess :reel-length rlen :user (Some user) :router authed-route-twig :count (Some sess-count) :color (Some color-hex) :today $ Some $ :today db
              .to-twig-val view
          :schema $ quote $ Fn TimegrassDb TimegrassSession Number Number (-> diff/TwigVal)
        'project-members $ %{} 'CodeEntry
          :doc "|Project connected sessions map sid -> Option username."
          :code $ quote $ defn project-members (sessions users)
            &map:fold-kv sessions ({})
              fn (acc sid sess)
                let
                    uname? $ match (:user-id sess)
                      (:none) None
                      (:some uid)
                        match (&map:get users uid)
                          (:none) None
                          (:some u)
                            Some $ :name u
                  assoc acc sid uname?
          :schema $ quote $ Fn (Map Number TimegrassSession) (Map String TimegrassUser)
            -> $ Map Number $ Option String
        'reel-op-mutates-db? $ %{} 'CodeEntry
          :doc "|Determine whether a ReelOp mutates persisted state."
          :code $ quote $ defn reel-op-mutates-db? (db op _sid)
            match op
              (:reset) true
              (:merge) true
              (:domain wop)
                match wop
                  (:user/sign-up creds)
                    match
                      find-user-by-name (:users db) (:username creds)
                      (:some _) false
                      (:none) true
                  (:today _) true
                  (:task/create-working _) true
                  (:task/remove-working _) true
                  (:task/finish-working _) true
                  (:task/update-working _) true
                  (:task/touch-working _) true
                  (:task/put-back _) true
                  (:task/pend _) true
                  (:note/add _) true
                  (:note/edit _) true
                  (:note/remove _) true
                  _ false
          :schema $ quote $ Fn TimegrassDb (reel/ReelOp WireOp) Number (-> Bool)
        'req-num-field $ %{} 'CodeEntry (:doc "|Decode required Number field from EdnNode :map.")
          :code $ quote $ defn req-num-field (doc map-idx key-tag label)
            match (edn/map-get-tag doc map-idx key-tag)
              (:none)
                Result :err $ edn/cat $ [] "|Missing :" key-tag "| in " label
              (:some v-idx) (edn/as-number doc v-idx)
          :schema $ quote $ Fn edn/EdnDoc Number String String
            -> $ Result Number String
        'req-str-field $ %{} 'CodeEntry (:doc "|Decode required String field from EdnNode :map.")
          :code $ quote $ defn req-str-field (doc map-idx key-tag label)
            match (edn/map-get-tag doc map-idx key-tag)
              (:none)
                Result :err $ edn/cat $ [] "|Missing :" key-tag "| in " label
              (:some v-idx) (edn/as-string doc v-idx)
          :schema $ quote $ Fn edn/EdnDoc Number String String
            -> $ Result String String
        'twig-authed-router $ %{} 'CodeEntry
          :doc "|Encode authenticated session router with projected :data."
          :code $ quote $ defn twig-authed-router (db sess user)
            let
                r $ :router sess
                data-fn $ twig-authed-router-data db user
                name-str $ match r
                  (:home) |home
                  (:profile) |profile
                  (:history _) |history
                  (:notes _) |notes
              diff/TwigVal :map $ []
                diff/twig-entry-tag |name $ diff/TwigVal :tag name-str
                diff/twig-entry-tag |data $ data-fn r
                diff/twig-entry-tag |router $ diff/TwigVal :nil
          :schema $ quote $ Fn TimegrassDb TimegrassSession TimegrassUser (-> diff/TwigVal)
        'twig-authed-router-data $ %{} 'CodeEntry
          :doc "|Build TwigVal :data for an authenticated session route."
          :code $ quote $ defn twig-authed-router-data (db user)
            fn (r)
              match r
                (:home)
                  diff/TwigVal :map $ [] $ diff/twig-entry-tag |tasks
                    twig-tasks-map $ :working $ :tasks user
                (:history hr)
                  diff/TwigVal :map $ []
                    diff/twig-entry-tag |tasks $ twig-tasks-by-week hr $ :finished (:tasks user)
                    diff/twig-entry-tag |week $ twig-history-route-map hr
                (:notes nr)
                  twig-notes-by-month nr $ :notes user
                (:profile)
                  cr/twig-profile-map $ project-members (:sessions db) (:users db)
          :schema $ quote $ Fn TimegrassDb TimegrassUser
            -> $ Fn TimegrassRoute $ -> diff/TwigVal
        'twig-history-route-map $ %{} 'CodeEntry (:doc "|Encode HistoryRoute into TwigVal.")
          :code $ quote $ defn twig-history-route-map (hr)
            diff/twig-fields $ []
              diff/twig-field :year $ diff/num->twig-val $ :year hr
              diff/twig-field :week $ diff/num->twig-val $ :week hr
              diff/twig-field :start $ diff/str->twig-val $ :start hr
              diff/twig-field :end $ diff/str->twig-val $ :end hr
          :schema $ quote $ Fn HistoryRoute (-> diff/TwigVal)
        'twig-note $ %{} 'CodeEntry (:doc "|Encode NoteRecord into TwigVal.")
          :code $ quote $ defn twig-note (n)
            let
                base $ []
                  diff/twig-entry-tag |id $ diff/TwigVal :string $ :id n
                  diff/twig-entry-tag |text $ diff/TwigVal :string $ :text n
                  diff/twig-entry-tag |time $ diff/TwigVal :number $ :time n
              diff/TwigVal :map $ append-twig-opt-num base |updated-time $ :updated-time n
          :schema $ quote $ Fn NoteRecord (-> diff/TwigVal)
        'twig-notes-by-month $ %{} 'CodeEntry
          :doc "|Filter notes matching NotesRoute year and 0-based month into TwigVal."
          :code $ quote $ defn twig-notes-by-month (nr notes)
            let
                target-y $ :year nr
                target-m $ &+ (:month nr) 1
              diff/TwigVal :map $ &map:fold-kv notes ([])
                fn (acc k n)
                  let
                      ym $ ms->year-month $ :time n
                    if
                      and
                        &= (:year ym) target-y
                        &= (:month ym) target-m
                      append acc $ diff/twig-entry-str k $ twig-note n
                      , acc
          :schema $ quote $ Fn NotesRoute (Map String NoteRecord) (-> diff/TwigVal)
        'twig-notes-route-map $ %{} 'CodeEntry (:doc "|Encode NotesRoute into TwigVal.")
          :code $ quote $ defn twig-notes-route-map (nr)
            diff/twig-fields $ []
              diff/twig-field :year $ diff/num->twig-val $ :year nr
              diff/twig-field :month $ diff/num->twig-val $ :month nr
          :schema $ quote $ Fn NotesRoute (-> diff/TwigVal)
        'twig-opt-num $ %{} 'CodeEntry
          :doc "|Encode Option Number as TwigVal :number or :nil."
          :code $ quote $ defn twig-opt-num (o)
            match o
              (:none) (diff/TwigVal :nil)
              (:some n) (diff/TwigVal :number n)
          :schema $ quote $ Fn (Option Number) (-> diff/TwigVal)
        'twig-session $ %{} 'CodeEntry
          :doc "|Encode TimegrassSession matching app.schema/session-to-map."
          :code $ quote $ defn twig-session (s)
            let
                base $ []
                  diff/twig-field :id $ diff/num->twig-val $ :id s
                  diff/twig-field :router $ .to-twig-val $ :router s
                  diff/twig-field :messages $ cr/twig-messages-map $ :messages s
                with-uid $ append-twig-opt-str base |user-id $ :user-id s
              diff/twig-fields $ append-twig-opt-str with-uid |nickname $ :nickname s
          :schema $ quote $ Fn TimegrassSession (-> diff/TwigVal)
        'twig-session-route $ %{} 'CodeEntry
          :doc "|Encode TimegrassRoute matching app.schema/route-to-map."
          :code $ quote $ defn twig-session-route (r)
            match r
              (:home)
                diff/twig-fields $ []
                  diff/twig-field :name $ diff/tag->twig-val :home
                  diff/twig-field :data $ diff/TwigVal :nil
                  diff/twig-field :router $ diff/TwigVal :nil
              (:profile)
                diff/twig-fields $ []
                  diff/twig-field :name $ diff/tag->twig-val :profile
                  diff/twig-field :data $ diff/TwigVal :nil
                  diff/twig-field :router $ diff/TwigVal :nil
              (:history hr)
                diff/twig-fields $ []
                  diff/twig-field :name $ diff/tag->twig-val :history
                  diff/twig-field :data $ .to-twig-val hr
                  diff/twig-field :router $ diff/TwigVal :nil
              (:notes nr)
                diff/twig-fields $ []
                  diff/twig-field :name $ diff/tag->twig-val :notes
                  diff/twig-field :data $ .to-twig-val nr
                  diff/twig-field :router $ diff/TwigVal :nil
          :schema $ quote $ Fn TimegrassRoute (-> diff/TwigVal)
        'twig-task $ %{} 'CodeEntry (:doc "|Encode TaskRecord into TwigVal.")
          :code $ quote $ defn twig-task (t)
            let
                base $ []
                  diff/twig-entry-tag |id $ diff/TwigVal :string $ :id t
                  diff/twig-entry-tag |text $ diff/TwigVal :string $ :text t
                  diff/twig-entry-tag |detail $ diff/TwigVal :string $ :detail t
                  diff/twig-entry-tag |pending? $ diff/TwigVal :bool $ :pending? t
                with-ct $ append-twig-opt-num base |created-time $ :created-time t
                with-tt $ append-twig-opt-num with-ct |touched-time $ :touched-time t
                with-ft $ append-twig-opt-num with-tt |finished-time $ :finished-time t
              diff/TwigVal :map $ append-twig-opt-num with-ft |archived-time $ :archived-time t
          :schema $ quote $ Fn TaskRecord (-> diff/TwigVal)
        'twig-tasks-by-week $ %{} 'CodeEntry
          :doc "|Filter finished tasks within HistoryRoute time window and encode into TwigVal."
          :code $ quote $ defn twig-tasks-by-week (hr finished-tasks)
            let
                start-ms $ parse-iso-ms $ :start hr
                end-ms $ parse-iso-ms $ :end hr
              diff/TwigVal :map $ &map:fold-kv finished-tasks ([])
                fn (acc k t)
                  match (:finished-time t)
                    (:none) acc
                    (:some ft)
                      if
                        and (&> ft start-ms) (&< ft end-ms)
                        append acc $ diff/twig-entry-str k $ twig-task t
                        , acc
          :schema $ quote $ Fn HistoryRoute (Map String TaskRecord) (-> diff/TwigVal)
        'twig-tasks-map $ %{} 'CodeEntry (:doc "|Encode Map String TaskRecord into TwigVal.")
          :code $ quote $ defn twig-tasks-map (m)
            diff/TwigVal :map $ &map:fold-kv m ([])
              fn (acc k t)
                append acc $ diff/twig-entry-str k $ twig-task t
          :schema $ quote $ Fn (Map String TaskRecord) (-> diff/TwigVal)
        'twig-user-view $ %{} 'CodeEntry
          :doc "|Encode public TimegrassUser projection omitting password, tasks, and notes."
          :code $ quote $ defn twig-user-view (u)
            let
                base $ []
                  diff/twig-entry-tag |id $ diff/TwigVal :string $ :id u
                  diff/twig-entry-tag |name $ diff/TwigVal :string $ :name u
                with-nn $ append-twig-opt-str base |nickname $ :nickname u
              diff/TwigVal :map $ append-twig-opt-str with-nn |avatar $ :avatar u
          :schema $ quote $ Fn TimegrassUser (-> diff/TwigVal)
        'update-authed-user $ %{} 'CodeEntry
          :doc "|Transform the authenticated user for session sid."
          :code $ quote $ defn update-authed-user (db sid f)
            match
              &map:get (:sessions db) sid
              (:none) (ApplyOutcome :db db :dirty false)
              (:some sess)
                match (:user-id sess)
                  (:none) (ApplyOutcome :db db :dirty false)
                  (:some uid)
                    match
                      &map:get (:users db) uid
                      (:none) (ApplyOutcome :db db :dirty false)
                      (:some u)
                        let
                            next-u $ f u
                            next-db $ TimegrassDb :today (:today db) :users
                              assoc (:users db) uid next-u
                              , :sessions $ :sessions db
                          ApplyOutcome :db next-db :dirty true
          :schema $ quote $ Fn TimegrassDb Number
            Fn TimegrassUser $ -> TimegrassUser
            -> ApplyOutcome
        'update-sess $ %{} 'CodeEntry (:doc "|Replace session at sid in TimegrassDb.")
          :code $ quote $ defn update-sess (db sid next-sess dirty)
            let
                next-db $ TimegrassDb :today (:today db) :users (:users db) :sessions $ assoc (:sessions db) sid next-sess
              ApplyOutcome :db next-db :dirty dirty
          :schema $ quote $ Fn TimegrassDb Number TimegrassSession Bool (-> ApplyOutcome)
        'with-user-tasks $ %{} 'CodeEntry (:doc "|Replace :tasks on TimegrassUser.")
          :code $ quote $ defn with-user-tasks (u next-tasks)
            TimegrassUser :id (:id u) :name (:name u) :nickname (:nickname u) :avatar (:avatar u) :password (:password u) :tasks next-tasks :notes $ :notes u
          :schema $ quote $ Fn TimegrassUser UserTasks (-> TimegrassUser)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi-model $ :require (calcit.std.cirru-edn :as edn)
          calcit.std.pure :refer $ md5 hex-color-from-seed
          cumulo-reel.core :as reel
          cumulo-reel.realtime :as cr
          recollect.edn-diff :as diff
    'app.wasi-server $ %{} 'FileEntry
      :defs $ {}
        '*client-states $ %{} 'CodeEntry (:doc "|Per-session synchronization state map.")
          :code $ quote $ defref *client-states
            assert-type ({}) (Map Number ClientSyncState)
          :schema $ quote $ Ref (Map Number ClientSyncState)
        '*reel $ %{} 'CodeEntry (:doc "|Closed typed Cumulo reel state.")
          :code $ quote $ defref *reel
            assert-type
              reel/init-typed-reel $ model/empty-db
              reel/TypedReelState model/TimegrassDb model/WireOp Number String
          :schema $ quote $ Ref (reel/TypedReelState model/TimegrassDb model/WireOp Number String)
        '*sync-revision $ %{} 'CodeEntry (:doc "|Monotonic server projection revision counter.")
          :code $ quote $ defref *sync-revision 0
          :schema $ quote $ Ref Number
        'ClientSyncState $ %{} 'CodeEntry
          :doc "|Per-client revision and ACK sync state for Timegrass WASI component."
          :code $ quote $ defstruct ClientSyncState (:status Tag) (:needs-snapshot? Bool) (:acked-rev Number) (:sent-rev Number)
            :acked-store $ Option recollect.edn-diff/TwigVal
            :sent-store $ Option recollect.edn-diff/TwigVal
          :schema $ quote StructDef
        'SyncAcc $ %{} 'CodeEntry
          :doc "|Pure accumulator collecting updated client sync states and outbound frames."
          :code $ quote $ defstruct SyncAcc
            :states $ Map Number app.wasi-server/ClientSyncState
            :frames $ List rt/OutboundFrame
          :schema $ quote StructDef
        'export-snapshot $ %{} 'CodeEntry
          :doc "|Serialize persisted Timegrass database to storage.cirru Cirru EDN."
          :code $ quote $ defwasm-export export-snapshot ()
            model/fmt-db-snapshot $ :db @*reel
          :schema $ quote $ Fn (-> String) (:features :state)
        'handle-sync-ack! $ %{} 'CodeEntry
          :doc "|Promote acknowledged projection baseline and flush any newer dirty revision."
          :code $ quote $ defn handle-sync-ack! (sid ack-rev now-ms)
            let
                states @*client-states
              match (&map:get states sid)
                (:none) ([])
                (:some cs)
                  if
                    not= ack-rev $ :sent-rev cs
                    []
                    let
                        promoted-store $ match (:sent-store cs)
                          (:some s) (Some s)
                          (:none) (:acked-store cs)
                        next-cs $ ClientSyncState :status (:status cs) :needs-snapshot? false :acked-rev ack-rev :sent-rev (:sent-rev cs) :acked-store promoted-store :sent-store None
                      reset! *client-states $ assoc states sid next-cs
                      if (&> @*sync-revision ack-rev) (sync-one-session! sid now-ms) ([])
          :schema $ quote $ Fn Number Number Number
            -> $ List rt/OutboundFrame
            :features :state
        'init-state $ %{} 'CodeEntry
          :doc "|Initialize or restore Timegrass server state from storage.cirru Cirru EDN."
          :code $ quote $ defwasm-export init-state (snapshot-edn)
            match (model/parse-db-snapshot snapshot-edn)
              (:err msg)
                Result :err $ rt/EngineError :invalid-snapshot msg
              (:ok next-db)
                do
                  reset! *reel $ assert-type (reel/init-typed-reel next-db) (reel/TypedReelState model/TimegrassDb model/WireOp Number String)
                  reset! *sync-revision 0
                  reset! *client-states $ {}
                  Result :ok &unit
          :schema $ quote $ Fn String
            -> $ Result Unit rt/EngineError
            :features :state
        'initial-client-sync $ %{} 'CodeEntry
          :doc "|Initialize newly connected client in active snapshot-pending state."
          :code $ quote $ defn initial-client-sync ()
            ClientSyncState :status :active :needs-snapshot? true :acked-rev 0 :sent-rev 0 :acked-store None :sent-store None
          :schema $ quote $ Fn (-> ClientSyncState)
        'main! $ %{} 'CodeEntry
          :doc "|Entry stub for native calcit check/test compatibility."
          :code $ quote $ defn main! () &unit
          :schema $ quote $ Fn (-> Unit)
        'on-connect $ %{} 'CodeEntry (:doc "|Handle newly connected WebSocket session sid.")
          :code $ quote $ defwasm-export on-connect (sid now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
                r @*reel
                outcome $ model/apply-connect (:db r) sid-num
                next-reel $ reel/TypedReelState :base (:base r) :db (:db outcome) :records (:records r) :merged? $ :merged? r
              reset! *reel next-reel
              reset! *client-states $ assoc @*client-states sid-num $ initial-client-sync
              let
                  frames $ sync-all-sessions! now-num
                Result :ok $ rt/StepResult :frames frames :dirty false :reel-length $ rt/to-u32
                  &list:count $ :records next-reel
          :schema $ quote $ Fn UInt32 UInt64
            -> $ Result rt/StepResult rt/EngineError
            :features :state
        'on-disconnect $ %{} 'CodeEntry
          :doc "|Handle WebSocket disconnect and notify interested sessions."
          :code $ quote $ defwasm-export on-disconnect (sid now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
                r @*reel
                outcome $ model/apply-disconnect (:db r) sid-num
                next-reel $ reel/TypedReelState :base (:base r) :db (:db outcome) :records (:records r) :merged? $ :merged? r
              reset! *reel next-reel
              swap! *client-states dissoc sid-num
              let
                  frames $ sync-all-sessions! now-num
                Result :ok $ rt/StepResult :frames frames :dirty false :reel-length $ rt/to-u32
                  &list:count $ :records next-reel
          :schema $ quote $ Fn UInt32 UInt64
            -> $ Result rt/StepResult rt/EngineError
            :features :state
        'on-message $ %{} 'CodeEntry
          :doc "|Handle Timegrass ClientMessage sync control and business operations."
          :code $ quote $ defwasm-export on-message (sid payload op-id now-ms)
            let
                sid-num $ &+ sid 0
                now-num $ &+ now-ms 0
              match (model/parse-client-msg payload)
                (:err msg)
                  Result :err $ rt/classify-wire-error msg
                (:ok cmsg)
                  match cmsg
                    (:sync/heartbeat _rev)
                      let
                          pong $ rt/OutboundFrame :sid sid :payload "|:: :effect/pong"
                          r @*reel
                        Result :ok $ rt/StepResult :frames ([] pong) :dirty false :reel-length $ rt/to-u32
                          &list:count $ :records r
                    (:sync/idle _rev)
                      let
                          states @*client-states
                          cs $ .unwrap-or (&map:get states sid-num) (initial-client-sync)
                          next-cs $ ClientSyncState :status :idle :needs-snapshot? (:needs-snapshot? cs) :acked-rev (:acked-rev cs) :sent-rev (:sent-rev cs) :acked-store (:acked-store cs) :sent-store $ :sent-store cs
                          r @*reel
                        reset! *client-states $ assoc states sid-num next-cs
                        Result :ok $ rt/StepResult :frames ([]) :dirty false :reel-length $ rt/to-u32
                          &list:count $ :records r
                    (:sync/active _rev)
                      let
                          states @*client-states
                          cs $ .unwrap-or (&map:get states sid-num) (initial-client-sync)
                          next-cs $ ClientSyncState :status :active :needs-snapshot? (:needs-snapshot? cs) :acked-rev (:acked-rev cs) :sent-rev (:sent-rev cs) :acked-store (:acked-store cs) :sent-store $ :sent-store cs
                          r @*reel
                        reset! *client-states $ assoc states sid-num next-cs
                        let
                            frames $ if (:needs-snapshot? next-cs) (sync-one-session! sid-num now-num) ([])
                          Result :ok $ rt/StepResult :frames frames :dirty false :reel-length $ rt/to-u32
                            &list:count $ :records r
                    (:sync/resume _rev)
                      let
                          states @*client-states
                          cs $ .unwrap-or (&map:get states sid-num) (initial-client-sync)
                          next-cs $ ClientSyncState :status :active :needs-snapshot? true :acked-rev (:acked-rev cs) :sent-rev (:sent-rev cs) :acked-store (:acked-store cs) :sent-store $ :sent-store cs
                          r @*reel
                        reset! *client-states $ assoc states sid-num next-cs
                        let
                            frames $ sync-one-session! sid-num now-num
                          Result :ok $ rt/StepResult :frames frames :dirty false :reel-length $ rt/to-u32
                            &list:count $ :records r
                    (:sync/ack ack-rev)
                      let
                          frames $ handle-sync-ack! sid-num ack-rev now-num
                          r @*reel
                        Result :ok $ rt/StepResult :frames frames :dirty false :reel-length $ rt/to-u32
                          &list:count $ :records r
                    (:ping)
                      let
                          pong $ rt/OutboundFrame :sid sid :payload "|:: :effect/pong"
                          r @*reel
                        Result :ok $ rt/StepResult :frames ([] pong) :dirty false :reel-length $ rt/to-u32
                          &list:count $ :records r
                    (:dispatch action)
                      let
                          prev-reel @*reel
                          dirty $ model/reel-op-mutates-db? (:db prev-reel) action sid-num
                          next-reel $ reel/reel-reducer-pure prev-reel model/apply-wire-op-db action sid-num op-id now-num true
                        reset! *reel next-reel
                        let
                            frames $ sync-all-sessions! now-num
                          Result :ok $ rt/StepResult :frames frames :dirty dirty :reel-length $ rt/to-u32
                            &list:count $ :records next-reel
          :schema $ quote $ Fn UInt32 String String UInt64
            -> $ Result rt/StepResult rt/EngineError
            :features :state
          :tests $ [] $ %{} 'TestEntry (:name |realtime-sync-ack-and-task-lifecycle)
            :code $ quote $ do (init-state |)
              let
                  c1 $ .unwrap $ on-connect (rt/to-u32 1) (rt/to-u64 1700000000000)
                  f1 $ &list:nth (:frames c1) 0
                assert= 1 $ &list:count $ :frames c1
                assert= true $ &>=
                  &str:find-index (:payload f1) "|:: :snapshot 1"
                  , 0
              let
                  a1 $ .unwrap $ on-message (rt/to-u32 1) "|:: :sync/ack 1" |op-ack (rt/to-u64 1700000000100)
                  hb $ .unwrap $ on-message (rt/to-u32 1) "|:: :sync/heartbeat 1" |op-hb (rt/to-u64 1700000000200)
                assert= 0 $ &list:count $ :frames a1
                assert= "|:: :effect/pong" $ :payload $ &list:nth (:frames hb) 0
              let
                  r2 $ .unwrap $ on-message (rt/to-u32 1) "|:: :dispatch $ :: :user/sign-up $ [] |wasi-user |pw123" |op-2 (rt/to-u64 1700000000300)
                  f2 $ &list:nth (:frames r2) 0
                assert= true $ :dirty r2
                assert= 1 $ &list:count $ :frames r2
                assert= true $ &>=
                  &str:find-index (:payload f2) "|:: :patch 1 2"
                  , 0
              let
                  r3 $ .unwrap $ on-message (rt/to-u32 1) "|:: :dispatch $ :: :task/create-working |ShipWasi" |op-3 (rt/to-u64 1700000000400)
                  snap $ export-snapshot
                assert= true $ :dirty r3
                assert= true $ &>= (&str:find-index snap |ShipWasi) 0
              init-state |
            :tags $ #{} :wasi-server
        'reload! $ %{} 'CodeEntry (:doc "|Reload hook stub.")
          :code $ quote $ defn reload! () &unit
          :schema $ quote $ Fn (-> Unit)
        'sync-all-sessions! $ %{} 'CodeEntry
          :doc "|Advance revision and compute outbound snapshot/patch frames for active sessions."
          :code $ quote $ defn sync-all-sessions! (now-ms)
            let
                rev $ &+ @*sync-revision 1
                _ $ reset! *sync-revision rev
                r @*reel
                db $ :db r
                rlen $ &list:count $ :records r
                states @*client-states
                init-acc $ SyncAcc :states ({}) :frames $ []
                next-acc $ &map:fold-kv (:sessions db) init-acc $ fn (acc sid _sess)
                  let
                      cs $ .unwrap-or (&map:get states sid) (initial-client-sync)
                      step $ sync-client-step sid cs db rlen rev now-ms
                      next-cs $ .unwrap-or
                        &map:get (:states step) sid
                        , cs
                      merged-states $ assoc (:states acc) sid next-cs
                      merged-frames $ if
                        &=
                          &list:count $ :frames step
                          , 0
                        :frames acc
                        append (:frames acc)
                          &list:nth (:frames step) 0
                    SyncAcc :states merged-states :frames merged-frames
              reset! *client-states $ :states next-acc
              :frames next-acc
          :schema $ quote $ Fn Number
            -> $ List rt/OutboundFrame
            :features :state
        'sync-client-step $ %{} 'CodeEntry
          :doc "|Compute :snapshot or :patch frame for one session."
          :code $ quote $ defn sync-client-step (sid cs db rlen rev now-ms)
            if
              not= (:status cs) :active
              SyncAcc :states
                assoc ({}) sid cs
                , :frames $ []
              let
                  next-view $ model/project-client-twig db
                    let
                        s? $ &map:get (:sessions db) sid
                      .unwrap-or s? $ model/empty-session sid
                    , rlen now-ms
                if
                  or (:needs-snapshot? cs)
                    .none? $ :acked-store cs
                  let
                      payload $ model/format-snapshot-frame rev next-view
                      next-cs $ ClientSyncState :status (:status cs) :needs-snapshot? false :acked-rev (:acked-rev cs) :sent-rev rev :acked-store (:acked-store cs) :sent-store $ Some next-view
                      f $ rt/OutboundFrame :sid (rt/to-u32 sid) :payload payload
                    SyncAcc :states
                      assoc ({}) sid next-cs
                      , :frames $ [] f
                  let
                      prev-view $ .unwrap $ :acked-store cs
                      changes $ edn-diff/diff-twig-val prev-view next-view
                    if
                      &= 0 $ &list:count changes
                      SyncAcc :states
                        assoc ({}) sid cs
                        , :frames $ []
                      if
                        &> (&list:count changes) 64
                        let
                            payload $ model/format-snapshot-frame rev next-view
                            next-cs $ ClientSyncState :status (:status cs) :needs-snapshot? false :acked-rev (:acked-rev cs) :sent-rev rev :acked-store (:acked-store cs) :sent-store $ Some next-view
                            f $ rt/OutboundFrame :sid (rt/to-u32 sid) :payload payload
                          SyncAcc :states
                            assoc ({}) sid next-cs
                            , :frames $ [] f
                        let
                            payload $ model/format-patch-frame (:acked-rev cs) rev changes
                            next-cs $ ClientSyncState :status (:status cs) :needs-snapshot? false :acked-rev (:acked-rev cs) :sent-rev rev :acked-store (:acked-store cs) :sent-store $ Some next-view
                            f $ rt/OutboundFrame :sid (rt/to-u32 sid) :payload payload
                          SyncAcc :states
                            assoc ({}) sid next-cs
                            , :frames $ [] f
          :schema $ quote $ Fn Number ClientSyncState model/TimegrassDb Number Number Number (-> SyncAcc)
        'sync-one-session! $ %{} 'CodeEntry
          :doc "|Emit immediate snapshot or patch frame for a single session."
          :code $ quote $ defn sync-one-session! (sid now-ms)
            let
                rev $ &+ @*sync-revision 1
                _ $ reset! *sync-revision rev
                r @*reel
                db $ :db r
                rlen $ &list:count $ :records r
                states @*client-states
                cs $ .unwrap-or (&map:get states sid) (initial-client-sync)
                step $ sync-client-step sid cs db rlen rev now-ms
                next-cs $ .unwrap-or
                  &map:get (:states step) sid
                  , cs
              reset! *client-states $ assoc states sid next-cs
              :frames step
          :schema $ quote $ Fn Number Number
            -> $ List rt/OutboundFrame
            :features :state
      :ns $ %{} 'NsEntry $ :code
        quote $ ns app.wasi-server $ :require (app.wasi-model :as model) (cumulo-reel.core :as reel) (recollect.edn-diff :as edn-diff) (wss.realtime :as rt)
