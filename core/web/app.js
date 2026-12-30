/* HttpSapsan desktop mode: a live view of the traffic captured on the phone.
 *
 * Everything shown here comes from intercepted traffic and is attacker-controlled. The DOM is
 * built with createElement + textContent only (no HTML strings, no innerHTML), no href or src
 * is ever taken from a flow. The only URLs we put into the page are made here: blob: URLs with
 * an explicit raster image type (PNG, JPEG, GIF, WebP), and data: URLs for SVG. An SVG must not
 * become a blob: URL: opened on its own (copy the image address, open it in a new tab) a blob:
 * document runs in this origin without this page's CSP, so its scripts could call the API. A
 * data: document has an opaque origin, and top-level navigation to data: is blocked. */
(() => {
  'use strict';

  // ---------- Strings ----------

  // The texts of the page, one object per language under its code ("en", "uk", "pt-BR"). A key
  // missing in a language falls back to English. {name} is filled by t(); a counted text is an
  // object of plural forms, filled by plural().
  const L = {
    en: {
      loginTitle: 'Desktop mode',
      loginText: 'Enter the 6-digit code from HttpSapsan on the phone (Settings → Desktop mode).',
      codeLabel: 'Code',
      signIn: 'Sign in',
      codeLen: 'The code has 6 digits.',
      wrongCode: 'Wrong code. Attempts left: {n}.',
      wrongCodeNoN: 'Wrong code.',
      rotated: 'The code was changed after too many wrong attempts. Take the new code from the phone.',
      sessionEnded: 'The session has ended. Enter the code from the phone to sign in again.',
      tooMany: 'Too many attempts. Wait a minute and try again.',
      loginFailed: 'Sign-in failed (HTTP {n}).',
      noConn: 'No connection to the phone',
      connecting: 'Connecting…',
      capturing: 'Capturing',
      stopped: 'Capture stopped',
      paused: 'Updates paused',
      liveTitle: 'Live: the list updates as requests happen',
      logout: 'Log out',
      exportBtn: 'Export',
      exportHar: 'Export HAR',
      harAll: 'All requests ({n})',
      harFiltered: 'Filtered ({n})',
      harPreparing: 'Preparing HAR…',
      harFailed: 'HAR export failed',
      postmanNode: 'Export to Postman…',
      postmanTitle: 'Export to Postman',
      postmanName: 'Collection name',
      postmanPerEp: 'One request per endpoint',
      postmanPerEpHint: 'Endpoints are the same method and path; the latest call is kept, with its response as an example.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'All requests',
      postmanFilteredWhat: 'Filtered requests',
      postmanPreparing: 'Preparing the Postman collection…',
      postmanFailed: 'Postman export failed',
      exportAction: 'Export',
      cancel: 'Cancel',
      theme_phone: 'Theme: as on the phone',
      theme_auto: 'Theme: system',
      theme_light: 'Theme: light',
      theme_dark: 'Theme: dark',
      theme_warm: 'Theme: dark, warm',
      theme_dracula: 'Theme: Dracula',
      appearance: 'Appearance: theme and language',
      themeHead: 'Theme',
      themePhone: 'As on the phone',
      themeAuto: 'System',
      themeLight: 'Light',
      themeDark: 'Dark',
      themeWarm: 'Dark, warm',
      themeDracula: 'Dracula',
      langHead: 'Language',
      langAuto: 'Browser language',
      searchPh: 'Filter: method, host, path, status, app…',
      app: 'App',
      noApp: 'Unknown app',
      sentApp: 'Sent from HttpSapsan',
      treeTitle: 'Apps',
      treeSearch: 'Find an app, host or endpoint',
      treeCollapse: 'Collapse all',
      treeExpandAll: 'Expand all',
      treeNothing: 'Nothing found',
      treeWaiting: 'Apps appear here with their traffic',
      treeFilter: 'Show only this',
      treeUnfilter: 'Show all',
      treeExpand: 'Expand',
      treeFold: 'Collapse',
      copyName: 'Copy name',
      treeResize: 'Drag to resize the tree',
      moreActions: 'More actions',
      selectedN: '{n} selected',
      selectedWhat: 'Selected requests',
      clearBtn: 'Clear all requests',
      deleteShown: 'Delete shown ({n})',
      deleteShownQ: 'Delete {n}?',
      clearTitle: 'Clear all requests?',
      clearConfirm: 'They will be gone on the phone too. Pinned requests stay.',
      clearAction: 'Clear',
      cleared: 'Cleared',
      clearFailed: 'Could not clear (HTTP {n}).',
      deleteTitle: 'Delete requests?',
      deleteConfirm: '{n} will be deleted here and on the phone.',
      deleteAction: 'Delete',
      deleteOne: 'Delete',
      deleteN: 'Delete ({n})',
      deleted: 'Deleted',
      deletedN: 'Deleted: {n}',
      deleteFailed: 'Could not delete (HTTP {n}).',
      wrapTitle: 'Wrap long lines',
      indentN: 'Indent {n}',
      indentTitle: 'JSON indent: 2 or 4 spaces',
      highlightAll: 'Highlight all',
      graphqlQuery: 'GraphQL query',
      onlyDecrypted: 'Only decrypted',
      errors: 'Errors',
      reset: 'Reset',
      resetFilters: 'Reset filters',
      shownOf: '{a} of {b}',
      colApp: 'App',
      colMethod: 'Method',
      colStatus: 'Status',
      colSize: 'Size',
      pinned: 'Pinned',
      allRequests: 'All requests',
      waiting: 'Waiting for traffic…',
      waitingHint: 'Start capturing in HttpSapsan on the phone: requests appear here as they happen.',
      noMatch: 'Nothing matches the filter',
      noMatchHint: '{n} requests are hidden by the filter.',
      newAbove: '↑ {n} new',
      notDecrypted: 'Not decrypted',
      metaOnly: 'Metadata only',
      certRejectedPinned: 'The app rejected the HttpSapsan certificate{r} although it is in the system store: it most likely pins certificates. The host now goes through without decryption, metadata only.',
      handshakeDropped: 'The app closed the connection during the TLS handshake{r} without refusing the certificate. Browsers often cancel requests like this; if the app keeps doing it on this host, the host will go through without decryption.',
      certRejected: 'The app does not trust the HttpSapsan certificate in the user store{r}. Since Android 7 most apps trust only system certificates unless they allow user ones; some also pin. The host now goes through without decryption, metadata only.',
      certRejectedMissing: 'The app rejected the HttpSapsan certificate{r}: it is not installed on the phone, so no app trusts it. Install it from HttpSapsan on the phone. The host now goes through without decryption, metadata only.',
      errUnreachable: 'Cannot reach the server:{r}',
      errUpstream: 'Upstream:{r}',
      errTimeout: 'Connect timeout',
      icClientGone: "The app stopped waiting while the request was held; it was not sent",
      icRepeatAborted: "Aborted by HttpSapsan: the same request was aborted moments ago",
      icStoppedBefore: "Capture stopped before the request could be held; it was not sent",
      icAborted: "Aborted by HttpSapsan intercept: the request was not sent",
      icStoppedHeld: "Capture stopped while the request was held; it was not sent",
      unitB: 'B',
      unitKB: 'KB',
      unitMB: 'MB',
      unitMs: 'ms',
      unitS: 's',
      tcpConn: 'TCP connection',
      errShort: 'ERR',
      selectHint: 'Select a request to see its details',
      keysSelect: 'select',
      keysOpen: 'open',
      keysSearch: 'search',
      tabRequest: 'Request',
      tabResponse: 'Response',
      tabFrames: 'Frames',
      copyUrl: 'Copy URL',
      copyCurl: 'Copy as cURL',
      exportOne: 'Export HAR',
      close: 'Close',
      gone: 'This request no longer exists on the phone.',
      unavailable: 'Not available: HttpSapsan on the phone does not support this yet. Update it.',
      loadFailed: 'Could not load: {e}',
      loading: 'Loading…',
      connection: 'Connection',
      noTls: 'no TLS',
      clientAddr: 'Client {a}',
      serverAddr: 'Server {a}',
      kTiming: 'Timing',
      timeSend: 'Sending',
      timeWait: 'Waiting',
      timeReceive: 'Receiving',
      connReused: 'The connection was already open',
      started: 'Started',
      duration: 'Duration',
      sentBytes: 'Sent: {n} B',
      receivedBytes: 'Received: {n} B',
      error: 'Error',
      pinnedYes: 'Pinned',
      st_active: 'In progress',
      st_done: 'Done',
      st_error: 'Error',
      c1xx: 'Informational',
      c2xx: 'Success',
      c3xx: 'Redirect',
      c4xx: 'Client error',
      c5xx: 'Server error',
      requestLine: 'Request line',
      query: 'Query parameters',
      headers: 'Headers',
      cookies: 'Cookies',
      body: 'Body',
      noHeaders: 'No headers',
      noResponse: 'No response yet',
      ndTunnel: 'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. Usually the app does not trust a user certificate; it may also pin certificates, or the host is on the bypass list.',
      ndTunnelPinned: 'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. The certificate is in the system store, so the app most likely pins certificates, or the host is on the bypass list.',
      ndTunnelMissing: 'This TLS connection went through without decryption, so its headers and body are not visible, only metadata. The HttpSapsan certificate is not installed on the phone, so apps do not trust it; the host may also be on the bypass list.',
      ndTls: 'The connection was decrypted, but it does not carry HTTP, so there are no headers to show.',
      ndTcp: 'This is a plain TCP connection, not HTTP: only its size is recorded.',
      m_format: 'Format',
      m_tree: 'Tree',
      m_text: 'Text',
      m_hex: 'Hex',
      m_image: 'Image',
      m_proto: 'Protobuf',
      pbGuessed: 'The Content-Type does not say protobuf: the body is read as protobuf because it parses as one.',
      pbNoSchema: 'Without a schema: field numbers and wire types only.',
      pbMessage: 'Message {n}',
      pbFields: '{n} fields',
      pbTrailers: 'Trailers',
      pbCompressed: 'compressed, could not unpack',
      pbFlag: 'protobuf',
      growing: 'still arriving',
      growingTitle: 'The response is still arriving: {n} so far. Refresh to see the rest.',
      refreshBody: 'Refresh',
      decoded: 'decoded',
      truncated: 'truncated',
      decodedTitle: 'Decompressed from the Content-Encoding',
      truncatedTitle: 'The phone kept only the beginning of this body',
      emptyBody: 'Empty body',
      searchBody: 'Search in body',
      prevMatch: 'Previous match (Shift+Enter)',
      nextMatch: 'Next match (Enter)',
      hitsMore: '{n} more not shown',
      copyBody: 'Copy body',
      m_parts: 'Parts',
      saveBody: 'Save the body as a file',
      savePart: 'Save this part',
      saveTrunc: 'Saved only the beginning: the phone kept part of this body',
      noParts: 'Could not find the parts of this multipart body',
      moreBytes: '… {n} more bytes',
      moreItems: '… {n} more',
      bigPlain: 'The body is large, so it is shown without highlighting.',
      imageFailed: 'Cannot render the image',
      items: '{n} items',
      keys: '{n} keys',
      frames: 'Frames: {n}',
      lastFrames: 'showing the last {n}',
      noFrames: 'No frames yet',
      copied: 'Copied',
      curlBodyFile: 'cURL copied. Save the binary body separately as body.bin',
      copyFailed: 'Could not copy',
      curlNone: 'No cURL for this request',
      // Request editor
      newRequest: 'New request',
      paneDetails: 'Details',
      noDrafts: 'No drafts',
      replay: 'Replay',
      replayTitle: 'Send this request again, unchanged',
      clone: 'Clone',
      copyPrefix: 'Copy',
      closeDraft: 'Close draft',
      tooManyDrafts: 'Delete drafts you do not need under "Drafts" first (50 at most).',
      methodLabel: 'Method',
      customMethod: 'Other…',
      methodPh: 'METHOD',
      send: 'Send',
      sending: 'Sending…',
      sentAs: 'Sent, request #{n}',
      openSent: 'Open',
      http1Only: 'HTTP/1.1 only',
      http1Title: 'Do not offer HTTP/2 to the server',
      addParam: 'Add parameter',
      addHeader: 'Add header',
      addField: 'Add field',
      hName: 'Name',
      hValue: 'Value',
      hKey: 'Key',
      hOn: 'Send this header',
      remove: 'Remove',
      b_none: 'None',
      b_text: 'Text',
      b_json: 'JSON',
      b_form: 'Form',
      noBody: 'The request has no body',
      formatJson: 'Format',
      jsonError: 'Invalid JSON: {e}',
      jsonJump: ' (click to go there)',
      noCt: 'No Content-Type header.',
      addCt: 'Add {v}',
      binBody: 'Binary body, {n} bytes (not editable)',
      binSent: 'It is sent as is.',
      dropBody: 'Remove body',
      b_mp: 'Form (multipart)',
      pickFile: 'Choose file',
      pickFileTitle: 'Send a file as the body; you can also drop it here',
      fileTooBig: 'The file is too large: the limit is {n}.',
      fileReadErr: 'Could not read the file.',
      fileBody: 'File {f}, {n} bytes',
      asText: 'Edit as text',
      addTextField: 'Add text field',
      addFileField: 'Add file field',
      replaceFile: 'Replace',
      noFileName: 'no file name',
      mpAuto: 'The Content-Type header with the boundary is set automatically.',
      mpEmpty: 'No fields. Add a text or file field, or drop files here.',
      lostBody: 'The body ({n} bytes) was too large to keep over a page reload.',
      bodyTrunc: 'The phone kept only the beginning of the captured body: it is sent shortened.',
      crlf: 'CRLF',
      crlfTitle: 'Send line breaks as \\r\\n (multipart needs this)',
      hostDiff: 'The Host header ({h}) differs from the host in the URL ({u}).',
      clAuto: 'Content-Length is set by the phone from the body.',
      hasCtrl: 'Contains invisible or direction-changing characters:',
      badMethod: 'The method may contain only Latin letters.',
      badUrl: 'The URL must start with http:// or https:// and name a host.',
      badUrlSpace: 'The URL contains a space or a control character. Encode it: a space is %20.',
      badHost: 'The address is not valid: check the host and the port.',
      varsNeedColl: 'Variables in double braces work only in requests of a collection.',
      hostH2: 'Over HTTP/2 the phone takes the host from the URL (:authority), so this Host header is not sent. Tick "HTTP/1.1 only" to send it.',
      sendFailed: 'Could not send: {e}',
      sendBad: 'The phone refused the request: check the method and the URL.',
      sendTooBig: 'The request is too large (over 48 MB).',
      sendForbidden: 'Refused (HTTP 403): open this page at the address HttpSapsan shows.',
      sendHttp: 'Could not send (HTTP {n}).',
      replaying: 'Sending…',
      sentChip: 'Sent',
      typeAll: 'All',
      ft_text: 'Text',
      ft_image: 'Image',
      ft_media: 'Media',
      ft_binary: 'Binary',
      colType: 'Type',
      kServer: 'Server',
      tlsYes: 'yes',
      // Intercept (held requests).
      icInd: { one: 'Intercept: {n} held', other: 'Intercept: {n} held' },
      auto_forward: 'forward unchanged',
      auto_synthetic: 'drop with 502',
      auto_abort: 'close the connection',
      heldHead: 'Held',
      heldHint: 'Click a request to change it before it goes',
      notifyBtn: 'Notifications',
      notifyTitle: 'Show a system notification when a request is held while this tab is in the background',
      notifyGranted: 'Notifications are on.',
      notifyDenied: 'Notifications are blocked for this page in the browser settings.',
      rulesBtn: 'Rules',
      rulesTitle: 'Intercept rules (read only: they change on the phone)',
      forwardAll: 'Forward all',
      forwardAllTitle: 'Send every held request on unchanged',
      heldForward: 'Forward',
      heldDrop: 'Drop',
      heldForwardTitle: 'Send it on unchanged',
      heldDropTitle: 'Answer the app with 502 Bad Gateway; the server gets nothing',
      heldOpenTitle: 'Open in the editor to change it',
      secLeft: '{s} s',
      autoIn_forward: 'forward in {s} s',
      autoIn_synthetic: 'drop in {s} s',
      autoIn_abort: 'close in {s} s',
      o_forwarded: 'forwarded',
      o_modified: 'forwarded with changes',
      o_synthetic: 'dropped (answer {n})',
      o_aborted: 'connection closed',
      o_autoForwarded: 'forwarded by the timer',
      o_autoSynthetic: 'dropped by the timer (answer {n})',
      o_autoAborted: 'closed by the timer',
      o_clientGone: 'the app stopped waiting',
      o_released: 'released unchanged',
      o_notHeld: 'not held',
      o_repeatDropped: 'dropped as a repeat',
      decidedPhone: 'Already decided on the phone: {o}.',
      decidedWeb: 'Already decided in another tab: {o}.',
      decidedSystem: 'Already decided: {o}.',
      decidedReleased: 'Released unchanged: intercept was switched off or the request was removed on the phone.',
      heldSentUnchanged: 'Forwarded unchanged: your edits were not sent. They stay here to send as a copy.',
      clientGone: 'The app no longer waits for the answer, so the request was not sent.',
      heldNoLonger: 'The request is no longer held.',
      notHeldBecause: 'not held: {r}',
      nh_no_observer: 'nobody was watching',
      nh_queue_full: 'too many requests held at once',
      nh_app_host_full: 'too many held for this app and host',
      nh_bytes_full: 'held bodies took all the memory set aside',
      nh_body_too_large: 'the body is over the limit',
      nh_body_unbounded: 'the body has no known end',
      nh_body_slow: 'the body came too slowly',
      nh_excluded: 'this kind is not intercepted (gRPC, SSE, CONNECT)',
      by_phone: 'on the phone',
      by_web: 'from the web',
      by_timer: 'by the timer',
      by_system: 'by HttpSapsan',
      heldFor: 'held {d}',
      notifHeld: 'Request held',
      rulesHead: 'Intercept rules',
      rulesNone: 'No rules yet: nothing is held.',
      ruleUnknownApp: 'unknown app',
      ruleHold: 'Hold',
      ruleSkip: 'Skip',
      ruleAnyMethod: 'any method',
      ruleAnyHost: 'any host',
      ruleAnyApp: 'any app',
      ruleHttpsOnly: 'HTTPS only',
      ruleOff: 'off',
      icTimer: 'Timer {s} s, then: {a}',
      icQuic: 'QUIC is blocked while intercept is on, so apps fall back to TCP.',
      icNoQuic: 'QUIC is not blocked: requests over HTTP/3 pass without a hold.',
      icReadOnly: 'Rules change on the phone.',
      icSwitch: 'Intercept',
      releasedN: 'Forwarded: {n}',
      heldDone: 'Done',
      heldInvalid: 'The phone refused the change: {e}',
      heldTab: 'Held',
      heldHostFixed: 'Only the path and query can change: the scheme, host and port stay as they were.',
      modForward: 'Edit and forward',
      modForwardTitle: 'Send it on with the changes made here',
      drop502: 'Drop (502)',
      dropAbort: 'Close the connection',
      extend15: '+15 s',
      extendTitle: 'Hold 15 s longer. Apps on OkHttp usually give up after about 7 s of waiting, whatever the timer says.',
      sendCopy: 'Send a copy',
      sendCopyTitle: 'Sends what is in the editor now as a new request from the phone',
      stHeld: 'held',
      openHeld: 'Open in the editor',
      kIntercept: 'Intercept',
      origRequest: 'Original request (before the change)',
      // Mocks and rewrites.
      mkBtn: 'Mocks',
      mkBtnTitle: 'Mocks and rewrites: answer instead of the server, change requests and responses',
      mkTitle: 'Mocks and rewrites',
      mkInd: { one: 'Mocks: {n} rule', other: 'Mocks: {n} rules' },
      mkIndTitle: 'Mock rules are on and change live traffic. Click to see them.',
      mkChip: 'Mocks',
      mkEnabled: 'Mocks on',
      mkEnabledTitle: 'The switch for all rules. Unlike intercept, mocks stay on when capture starts again.',
      mkStateOn: 'active',
      mkStateIdle: 'no rules on',
      mkStateOff: 'off',
      mkNew: 'New rule',
      mkNewRule: 'New rule',
      mkUnsaved: 'not saved',
      mkImport: 'Import',
      mkImportAdd: 'Import and add to the rules',
      mkImportReplace: 'Import in place of all rules',
      mkExport: 'Export to JSON',
      mkEmpty: 'No rules yet. Create one, or open a request and choose "Create a mock from this response" in its menu.',
      mkNoSel: 'Choose a rule on the left',
      mkOrderHint: 'Order matters: for each kind of change the first enabled rule that matches is used.',
      mkNotHere: 'Rules never touch the traffic of HttpSapsan itself, bypassed hosts (not decrypted), WebSocket handshakes and CONNECT. While mocks are on, QUIC is blocked so apps use TCP.',
      mkRuleOn: 'Rule on',
      mkUp: 'Move up',
      mkDown: 'Move down',
      mkHitsTitle: 'Matched: {n}. Last time: {t}.',
      mkHitsNever: 'Has not matched yet.',
      mkShadowed: 'Has no effect: “{r}” comes first for the same requests',
      mkShadowedMock: 'Has no effect: the mock “{r}” answers these requests',
      mkBypass: 'In some or all apps these hosts pass through undecrypted (bypass), so the rule does not apply there: {h}',
      mkName: 'Name',
      mkNamePh: 'Optional: shown in the list',
      mkAction: 'What it does',
      act_mock: 'Mock the response',
      act_rewriteResponse: 'Rewrite the response',
      act_rewriteRequest: 'Rewrite the request',
      actShort_mock: 'Mock',
      actShort_rewriteResponse: 'Response',
      actShort_rewriteRequest: 'Request',
      actHint_mock: 'HttpSapsan answers by itself: the server is not called. An intercept rule still holds the request first.',
      actHint_rewriteResponse: 'The request goes to the server; its answer is changed on the way back.',
      actHint_rewriteRequest: 'The request is changed before it goes to the server. Intercept and the other rules see the changed request.',
      mkMatch: 'Which requests',
      mkHosts: 'Hosts',
      mkHostsPh: 'api.example.com, *.example.com (empty: any host)',
      mkMethods: 'Methods',
      mkMethodsPh: 'GET, POST (empty: any)',
      mkPath: 'Path',
      mkPathPrefix: 'starts with',
      mkPathGlob: 'mask with *',
      mkPathPh: '/v1/users (empty: any path)',
      mkQuery: 'Query parameter',
      mkQueryName: 'Name',
      mkQueryValue: 'Value (empty: any, * allowed)',
      mkApps: 'Apps',
      mkAppsPh: 'package names (empty: any app; ? for traffic without an app)',
      mkAppsSeen: 'Add an app from the capture',
      mkAppsNone: 'No apps in the capture yet.',
      mkResponse: 'Response',
      mkRequest: 'Request',
      mkStatus: 'Status',
      mkStatusKeep: 'unchanged',
      mkStatusMockHint: 'From 200 to 599; empty means 200.',
      mkStatusHint: 'From 200 to 599; empty keeps the server\'s status.',
      mkHeadersHint: 'Content-Length is set by HttpSapsan. Content-Type is detected from the text or the file when it is not set here.',
      mkHeaderOps: 'Header changes',
      mkOp: 'Change',
      op_set: 'Set',
      op_add: 'Add',
      op_remove: 'Remove',
      mkAddChange: 'Add a change',
      mkHeaderOpsHint: 'Set replaces every header of that name, Add adds one more, Remove drops them. Content-Length, Transfer-Encoding and hop-by-hop headers are set by HttpSapsan.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding and hop-by-hop headers cannot be changed.',
      mkMethod: 'Method',
      mkMethodKeep: 'unchanged',
      mkNewPath: 'New path',
      mkNewPathPh: '/v2/users (without query; empty: unchanged)',
      mkQueryOps: 'Query parameter changes',
      mkAddParam: 'Add a parameter',
      bk_keep: 'Unchanged',
      bk_empty: 'Empty',
      bk_inline: 'Text',
      bk_file: 'File',
      bk_findReplace: 'Find and replace',
      mkBodyEmpty: 'The answer has no body.',
      mkBodyKeep: 'The body goes as it is.',
      mkInlineSize: '{s} of {n}',
      mkInlineOver: 'Over {n}: save it as a file.',
      mkToFile: 'Save as a file',
      mkInlineHint: 'Sent as UTF-8 text. For binary data or bodies over 1 MB use a file.',
      mkWholeHint: 'Replaces the whole body. A compressed answer is sent uncompressed.',
      mkBinary: 'Binary body, {n}',
      mkReplaceText: 'Every rule on the phone is replaced by the rules in the file, and the body files of the removed rules are deleted.',
      mkBinToText: 'Replace with text',
      mkPick: 'Choose a file',
      mkPickOther: 'Choose another file',
      mkDrop: 'or drop it here (up to {n})',
      mkUploading: 'Uploading: {p}%',
      mkUploadFail: 'Could not upload the file: {e}',
      mkFileTooBig: 'The file is larger than {n}.',
      mkNoSpace: 'Body files on the phone take {n} already: delete some rules first.',
      mkFileHint: 'Sent from the phone\'s storage as it is read, never loaded whole. Content-Type and Content-Length come from the file unless set above.',
      mkUseFileType: 'Use the file\'s type: {type}',
      mkFileReqHint: 'Sent from the phone\'s storage in place of the request body.',
      mkFind: 'Find',
      mkReplace: 'Replace with',
      mkRegex: 'Regular expression',
      mkIgnoreCase: 'Ignore case',
      mkAddPair: 'Add a pair',
      mkFrHint: 'Compressed bodies are unpacked and sent uncompressed. Bodies over {n} and streams (gRPC, SSE) pass unchanged. In a regular expression, $1 inserts the first group.',
      mkDelay: 'Delay',
      mkDelayL: 'Delay before the answer, seconds',
      mkDelayHint: 'From 0 to {n} s. Works with every kind of rule.',
      mkSave: 'Save',
      mkSaved: 'Saved on the phone.',
      mkRuleGone: 'This rule was deleted on the phone. Saving will create it again.',
      mkRevert: 'Undo changes',
      mkDelete: 'Delete rule',
      mkDelTitle: 'Delete the rule?',
      mkDelText: 'The rule "{n}" will be removed from the phone.',
      mkDelFile: 'Its body file {f} is deleted too: this cannot be undone.',
      mkDiscardTitle: 'Discard the changes?',
      mkDiscardText: 'The rule in the editor has changes that are not saved.',
      mkDiscard: 'Discard',
      mkReplaceTitle: 'Replace all rules?',
      mkReplaceOk: 'Replace',
      mkImported: 'Rules imported: {n}.',
      mkMissing: 'Turned off until their body file is chosen again: {ids}.',
      mkImportBad: 'Could not import: {e}',
      mkErrRule: 'Rule #{n}: {e}',
      mkFromFlow: 'Create a mock from this response',
      mkFromReq: 'Create mock',
      mkFromFlowNo: 'Cannot make a mock: {e}',
      tagMock: 'Mock',
      tagRewritten: 'Rewritten',
      tagMockTitle: 'Answered by mock rule #{n}: the server was not called',
      tagReqTitle: 'Request rewritten by rule #{n}',
      tagRespTitle: 'Response rewritten by rule #{n}',
      kMock: 'Mocks',
      tr_request: 'request rewritten (#{n})',
      tr_mock: 'answered by a mock (#{n})',
      tr_response: 'response rewritten (#{n})',
      tr_body: 'body changed',
      tr_delay: 'delayed by {d}',
      tr_skipped: 'rule #{n} skipped: {r}',
      sk_body_too_large: 'the body is over the limit for changes',
      sk_body_slow: 'the body came too slowly',
      sk_streaming: 'a stream (gRPC, SSE)',
      sk_undecodable: 'the body could not be unpacked',
      sk_file_missing: 'the body file is missing',
      sk_bad_url: 'the new URL could not be built',
      sk_client_body: 'the app\'s body could not be read',
      origReqMock: 'Request before rule #{n} changed it',
      origRespMock: 'Response before rule #{n} changed it',
      mkSameBody: 'unchanged',
      mkBodyNotKept: 'changed (the original is not kept)',
      me_name: 'the name is longer than 200 characters',
      me_delay: 'the delay must be from 0 to 60 s',
      me_status: 'the status must be a number from 200 to 599',
      me_notHeader: '{h} is not a header',
      me_headerName: 'invalid header name {h}',
      me_locked: '{h} cannot be changed: HttpSapsan sets it',
      me_headerValue: 'the value of header {h} has a line break or a character that is not allowed',
      me_method: 'invalid method {m}',
      me_newPath: 'the new path must start with / and have no query, spaces, quotes, braces, < > [ ] | \\ ^ ` or control characters (encode them with %)',
      me_hostInvalid: 'not a host: {h}. Enter a name like api.example.com, without https:// or a path; a port after a colon',
      me_pathStar: '"Starts with" compares the text as it is, * included. For a mask choose "Mask with *"',
      me_replaceLong: 'a find or replace text is longer than 64 KB',
      me_inlineTotal: 'text bodies of all rules together take more than {n} MB: save the big ones as files',
      me_queryParam: 'a query parameter has control characters or is too long',
      me_inline: 'a text body is at most 1 MB: use a file',
      me_noFile: 'no body file chosen',
      me_fileMissing: 'the body file is missing: choose it again',
      me_fileBig: 'the body file is larger than 100 MB',
      me_frMock: 'a mock answers with a whole body: find and replace is for rewrites',
      me_frPairs: 'find and replace needs from 1 to {n} pairs',
      me_frEmpty: 'a "Find" field is empty',
      me_regex: 'invalid regular expression: {e}',
      me_maxRules: 'at most {n} rules',
      me_notJson: 'not a JSON file',
      ff_noResp: 'the request has no response',
      ff_active: 'the response has not ended yet',
      ff_cut: 'the phone kept only the beginning of the body, so it cannot be copied whole',
      ff_undecodable: 'the response body could not be unpacked',
      // Counted texts: the forms of the language by Intl.PluralRules (one, few, many, other).
      requestsN: { one: '{n} request', other: '{n} requests' },
      shownRequestsN: { one: '{n} shown request', other: '{n} shown requests' },
      navTraffic: 'Traffic',
      navColls: 'Collections',
      navDrafts: 'Drafts',
      segRequests: 'Requests',
      tabParams: 'Parameters',
      keysSend: 'send',
      closeTab: 'Close tab',
      closeOthers: 'Close other tabs',
      changedMark: 'Changed',
      changedKept: 'Changed, the original is kept',
      changedSaved: 'Changed, not saved',
      revert: 'Revert',
      keptDraft: 'Kept in Drafts',
      draftsHint: 'Requests you write or change here stay until you close the browser tab.',
      respEmpty: 'The response appears here after you send the request',
      layCol: 'Stacked',
      layRow: 'Side by side',
      layNarrow: 'Not enough room: widen the window',
      modeEdit: 'Edit',
      modeView: 'View',
      addCookie: 'Add cookie',
      heldNone: 'Nothing is held now',
      heldOff: 'Intercept is off',
      coNew: 'New collection',
      coImport: 'Import',
      coExport: 'Export for Postman',
      coSearch: 'Search collections',
      coEmpty: 'No collections yet',
      coEmptyHint: 'Save requests from the traffic, or drop a Postman collection file here. Collections are kept on the phone.',
      coNewFolder: 'New folder',
      coRename: 'Rename',
      coVars: 'Variables',
      coVarsHint: 'A request can use them as {{name}}.',
      coAddVar: 'Add variable',
      coVarsPick: 'What is ticked becomes variables of “{name}”. The values are already taken from the requests.',
      coVarsNone: 'Without variables',
      coVarInUrl: '{name} in the URL',
      coVarUpdate: 'will be updated',
      coVarsN: 'variables: {n}',
      coVarTaken: 'This name is already taken',
      coExportTitle: 'Export the values too?',
      coExportText: 'Variables may hold tokens and keys. What is written in the requests themselves goes into the file as it is.',
      coExportWith: 'With the values',
      coCreate: 'Create',
      coDelQ: 'Delete “{c}”?',
      coDelColl: 'The collection is deleted from the phone: {n}. This cannot be undone.',
      coDelItem: 'It is deleted from the collection on the phone, with everything inside. This cannot be undone.',
      coImported: 'Imported “{c}”: {n}',
      coFailed: 'The phone refused: {e}',
      coSaveTo: 'Save to collection',
      coSaveTitle: 'Save to collection',
      coReqName: 'Request name',
      coWhich: 'Collection',
      coNewOpt: 'New collection…',
      coAdded: 'Added to “{c}”: {n}',
      coSame: 'already there: {n}',
      coNoBody: 'without a full body: {n}',
      coNothing: 'There is no HTTP request to save here',
      coSaved: 'Saved',
      coAuth: 'Authorization: {a}',
      coNoValue: 'No value for: {v}. Set it in the collection’s variables.',
      coErrTooMany: 'There can be at most {n} collections. Delete one first.',
      coErrTooLarge: 'A collection can be at most {n} MB.',
      coErrTooManyItems: 'A collection can have at most {n} folders and requests.',
      coErrGone: 'The collection is no longer there.',
      coErrItemGone: 'This item is no longer in the collection.',
      coErrVarName: 'A name cannot have braces in it',
      coErrFormat: 'Not a Postman collection of format v2.1 or v2.0.',
      coErrComplex: 'The collection file is broken or too complex.',
      coErrStorage: 'Could not write to the phone’s storage. Check for free space.',
      coErrNotJson: 'Not a collection file (JSON expected).',
      coVarDelText: 'Requests that will not be sent without it: {n}',
      coChanged: 'Replace the request on the phone?',
      coChangedText: 'It was changed after this tab read it. Saving puts what is in this tab in its place.',
      coFiles: 'Files are not kept in a Postman collection: choose them again before sending.',
      navFinds: 'Findings',
      navSteps: 'Steps',
      stepsEmptyText: 'On the phone, turn on the pictures of the screen on the overview, press Start and use the app. Each step shows the screen and the requests of that moment.',
      stepsEmptyTitle: 'No steps yet',
      stepN: 'Step {n}',
      stepBefore: 'Before',
      stepAfter: 'After',
      stepBackgroundN: 'In the background: {n}',
      pictureProtected: 'The app does not let this screen be filmed',
      pictureHidden: 'The app was not on the screen',
      pictureStopped: 'The filming had ended',
      pictureGone: 'Deleted to free up space',
      stepOnScreen: 'What was on the screen',
      stepsSelectedN: 'Selected: {n}',
      stepsSelectAll: 'Select all',
      stepsDeleteTitle: { one: 'Delete {n} step?', other: 'Delete {n} steps?' },
      stepsDeleteText: 'The pictures are deleted too. The requests stay in the list.',
      report: 'Report',
      reportReview: 'Everything on these pictures gets into the report. Paint over what others should not see, or take the picture out.',
      reportHide: 'Hide tokens and passwords',
      reportHideOn: 'Names, addresses and other personal data in the requests stay as they are.',
      reportHideOff: 'Whoever opens the report will see the tokens and passwords and may get into the account.',
      reportBodies: 'Bodies of requests and responses',
      reportPaint: 'Paint over',
      reportTakeOut: 'Take the picture out',
      reportPutBack: 'Put back',
      reportTakenOut: 'The picture was taken out',
      reportSave: 'Save',
      reportHidden: 'hidden',
      reportMessages: 'Messages',
      goBack: 'Previous',
      goOn: 'Next',
      reportCut: 'Only the beginning is shown, {size} in all',
      reportNoteHidden: 'Tokens, passwords and cookies are hidden. The same number stands for the same value.',
      reportNoteTime: 'The pictures and the requests are matched by time only: it is not certain that this very screen sent them.',
      choose: 'Choose',
      undo: 'Undo',
      done: 'Done',
      reportPaintHint: 'Draw a rectangle over what others should not see.',
      reportTooBig: 'The report is too big. Choose fewer steps.',
      findingsOff: 'The search for findings is turned off in the settings of the app.',
      findings: 'Security findings',
      findingsNone: 'Nothing found',
      findingsNoneText: 'Leaks and weak spots in the captured requests will show up here.',
      findingsSaveFalse: 'Save false ones to a file',
      findingsNoFalse: 'No finding is marked as false yet',
      findingsOpen: 'Open',
      findingsConfirmed: 'Confirmed',
      findingsNoOpen: 'No open findings',
      findingsNoOpenText: 'New ones will show up here.',
      findingsNoConfirmed: 'No confirmed findings yet',
      findingsNoConfirmedText: 'Open a finding and tap “Confirmed” if the problem is real.',
      findingsNoFalseText: 'Open a finding and tap “False” if there is no problem.',
      findingCheck: 'to check',
      findingConfirmed: 'Confirmed',
      findingFalse: 'False',
      findingsFalse: 'False',
      findingWhy: 'Why it matters',
      endpointsN: 'Endpoints ({n})',
      findingFix: 'How to fix it',
      findingRequests: 'Requests with this finding',
      findingSave: 'Save',
      findingSaved: 'Saved',
      findingSavedText: 'Saved with its request. It stays in “Saved findings” even if you delete the traffic.',
      findingsSaved: 'Saved findings',
      findingUnsaveTitle: 'Delete the saved finding?',
      findingUnsaveText: 'The requests saved with it are deleted, too.',
      findingsSavedNone: 'No saved findings',
      findingsSavedNoneText: 'Open a finding and tap “Save”. It stays here even when its request, host or app is gone.',
      findingRequestHeader: 'Request header',
      findingResponseHeader: 'Response header',
      riskHigh: 'High',
      riskMedium: 'Medium',
      riskLow: 'Low',
      findingsHigh: 'High',
      findingsMedium: 'Medium',
      findingsLow: 'Low',
      bodyHint: 'Request body',
      mockResponseBodyHint: 'Response body',
      showValue: 'Show the value',
      hideValue: 'Hide the value',
      fdSecretSent: 'The app sends a secret {name} key',
      fdSecretAnswer: 'Secret {name} key in a response',
      fdSecretWhy: 'Anyone who sees this traffic can take the key and act on behalf of the service: read its data or spend its money.',
      fdSecretFix: 'Revoke the key, issue a new one and keep it on the server only.',
      fdTokenElsewhere: 'The {host} token goes to another site',
      fdTokenElsewhereWhy: 'Whoever receives the token can sign in as the user.',
      fdTokenElsewhereFix: 'Send the token only to the server that issued it.',
      fdPasswordUrl: 'Password in the URL',
      fdPasswordUrlWhy: 'URLs stay in server logs, and the password stays there with them.',
      fdPasswordUrlFix: 'Send the password in the body of a POST request.',
      fdTokenUrl: 'Access token in the URL',
      fdTokenUrlWhy: 'URLs stay in logs and history. Whoever reads them there gets into the account.',
      fdTokenUrlFix: 'Send the token in the Authorization header.',
      fdCleartextLogin: 'Sign-in without encryption',
      fdCleartextLoginWhy: 'Anyone on the same Wi-Fi sees the password or the session and can sign in as the user.',
      fdCleartext: 'Requests without encryption',
      fdCleartextWhy: 'Anyone on the same Wi-Fi can read and change them.',
      fdPersonalClear: 'Personal data without encryption',
      fdPersonalClearWhy: 'Anyone on the same Wi-Fi can read the user\'s phone, name or date of birth.',
      fdCleartextFix: 'Move to HTTPS and turn off plain HTTP in the app.',
      fdJwtUnsigned: 'Token without a signature',
      fdJwtGuessable: 'Token with a guessable key: {key}',
      fdJwtForgeWhy: 'Anyone can make such a token for any user and sign in with it.',
      fdJwtForgeFix: 'Sign tokens with a long random key and refuse those without a signature.',
      fdJwtLong: { one: 'The token is valid for {n} day', other: 'The token is valid for {n} days' },
      fdJwtForever: 'The token never expires',
      fdJwtLongWhy: 'A stolen token goes on working all that time.',
      fdJwtLongFix: 'Issue tokens for minutes or hours and renew them with a refresh token.',
      fdPasswordAnswer: 'Password in a response',
      fdPasswordAnswerWhy: 'A password should never come back from the server, not even as a hash: a hash can be cracked.',
      fdPasswordAnswerFix: 'Remove this field from the response.',
      fdClientTrusted: 'The app sets “{field}” itself',
      fdClientTrustedWhy: 'If the server believes it, anyone can put in their own value. Change it in the request and see what the server does.',
      fdClientTrustedFix: 'Work the value out on the server and ignore the one that came.',
      fdObjectId: 'Access by number: {name}',
      fdObjectIdWhy: 'If the server does not check the owner, another number opens someone else\'s data. Try it with two accounts of your own.',
      fdObjectIdFix: 'Check on the server that the record belongs to the user.',
      fdSharedLogin: 'One login for every user: {login}',
      fdSharedLoginWhy: 'The app signs in as itself. Anyone can take this password out of the app and use the server in its name.',
      fdSharedLoginFix: 'Remove the password from the app, change it on the server and give access to each user separately.',
      fdUrlPhone: 'Phone number in the URL',
      fdUrlEmail: 'Email address in the URL',
      fdUrlPersonWhy: 'URLs stay in the logs of servers and proxies, and another number or address is easy to put in. Check what the server answers to it, with two accounts of your own.',
      fdUrlPersonFix: 'Send it in the request body and check on the server who is asking.',
      fdLookupPhone: 'A person is looked up by phone number',
      fdLookupEmail: 'A person is looked up by email',
      fdLookupWhy: 'If the server answers for any number or address, other people\'s data can be collected by trying them. Try it with two accounts of your own.',
      fdLookupFix: 'Return only the data of the user who is signed in.',
      fdServerError: 'The error gives away inner details: {what}',
      fdServerErrorWhy: 'It shows how the code and the database are built, which makes an attack easier.',
      fdServerErrorFix: 'Answer with a general message and keep the details in the server log.',
      fdDatabase: 'Database address with its password',
      fdDatabaseWhy: 'Anyone who sees it can sign in to the database and read or change everything in it, if the database is open to the internet.',
      fdDatabaseFix: 'Change the password, keep the address on the server only and close the database to outside connections.',
      fdServerFile: 'The server gives out its own file: {what}',
      fdServerFileWhy: 'Files of the server are not meant for users. One such file often means that others can be read too, passwords included.',
      fdServerFileFix: 'Do not build file paths from what the app sends, and check that code is run, not sent as text.',
      fdJavaObject: 'The app sends a Java object',
      fdJavaObjectWhy: 'If the server unpacks it without a check, a changed object can make it run someone else\'s code.',
      fdJavaObjectFix: 'Send plain data, such as JSON. If Java objects are needed, allow only known classes.',
      fdInternal: 'Internal address in a response',
      fdInternalWhy: 'It shows how the network behind the server is built.',
      fdInternalFix: 'Give out public addresses only.',
      fdVersion: 'The server tells its version: {version}',
      fdVersionWhy: 'Known holes of that version are easy to look up.',
      fdVersionFix: 'Hide the version in the server settings.',
      fdCard: 'Full card number in a response',
      fdCardWhy: 'Whoever gets the response gets the card number.',
      fdCardFix: 'Send only the last four digits.',
      fdTrackerEmail: 'E-mail address goes to analytics',
      fdTrackerPhone: 'Phone number goes to analytics',
      fdTrackerLocation: 'Location goes to analytics',
      fdTrackerIban: 'Bank account number goes to analytics',
      fdTrackerWhy: 'Another company gets the user\'s personal data, often without them knowing.',
      fdTrackerFix: 'Leave it out or send a random identifier instead.',
      secRulesTitle: 'Security rules',
      secRulesNone: 'No rules yet',
      rulesBuiltin: 'Built-in rules',
      rulesBuiltinNote: 'What the analyzer runs by. They cannot be edited, but any can be turned off or taken as the start of your own.',
      ruleNotReported: 'Low level: off until you turn it on.',
      rulesSearchHint: 'Name, id, pattern or field',
      ruleDeleted: 'Rule deleted',
      copyIt: 'Copy',
      ruleMakeOwn: 'Make my own from it',
      rulesNoneText: 'Add a rule, or import a shared set, to check the traffic for your own patterns.',
      ruleAdd: 'Add rule',
      ruleTitleLabel: 'Finding title',
      ruleLevel: 'Level',
      rulePatternKind: 'Match',
      ruleContains: 'Contains',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Ignore case',
      ruleWhere: 'Where to look',
      ruleWhereHint: 'Leave empty to search everywhere.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'Request headers',
      ruleWhereReqBody: 'Request body',
      ruleWhereRespHeader: 'Response headers',
      ruleWhereRespBody: 'Response body',
      ruleHost: 'Host (optional)',
      ruleMethod: 'Method (optional)',
      ruleWhyLabel: 'Why it matters (optional)',
      ruleFixLabel: 'How to fix (optional)',
      ruleDelete: 'Delete',
      ruleNeedsPattern: 'A rule needs a title and a pattern',
      rulesMine: 'My rules',
      rulesOnN: 'On ({n})',
      rulesOffN: 'Off ({n})',
      rulesCount: '{on} of {n} on',
      rulesShown: '{n} of {all}',
      rulesMoreN: 'Show more ({n})',
      rulesSort: 'Sort',
      rulesSortId: 'By number',
      rulesSortName: 'By name',
      rulesSortLevel: 'High level first',
      ruleBasedOn: 'Based on {id}',
      ruleBasedOnText: 'The check is the same as in the built-in rule, conditions included. The title, level, host, method and the lists below are yours.',
      ruleWordsHint: 'Separated by commas. Empty: as in the built-in rule.',
      ruleNeedsTitle: 'A rule needs a title',
      ruleBuiltinOn: '{id} is still on and will find the same',
      ruleTurnOff: 'Turn off',
      rulesImport: 'Import',
      rulesExport: 'Export',
      rulesBadFile: 'That file is not a rules list',
      rulesNoNew: 'No new rules',
      rulesImported: { one: '{n} rule added', other: '{n} rules added' },
      allHostsN: 'All ({n})',
      noMatches: 'No matches',
      regexGroupUnclosed: 'The bracket ( is not closed',
      regexGroupUnopened: 'An extra bracket )',
      regexClassUnclosed: 'The bracket [ is not closed',
      regexNothingToRepeat: 'Nothing before it to repeat',
      regexLookAround: '(?=…), (?!…) and (?<=…) are not supported',
      regexBackReference: 'References to groups, as \\1, are not supported',
      regexEscape: 'Unknown sequence after \\',
      regexTooBig: 'The pattern is too big',
      regexBad: 'A mistake in the regex: {reason}',
      regexAt: '{what}, character {n}',
    },
    uk: {
      loginTitle: 'Десктоп-режим',
      loginText: 'Введіть 6-значний код з HttpSapsan на телефоні (Налаштування → Десктоп-режим).',
      codeLabel: 'Код',
      signIn: 'Увійти',
      codeLen: 'Код складається з 6 цифр.',
      wrongCode: 'Невірний код. Залишилось спроб: {n}.',
      wrongCodeNoN: 'Невірний код.',
      rotated: 'Після 5 невдалих спроб код змінено. Візьміть новий код на телефоні.',
      sessionEnded: 'Сесію завершено. Щоб увійти знову, введіть код із телефона.',
      tooMany: 'Забагато спроб. Зачекайте хвилину й спробуйте знову.',
      loginFailed: 'Не вдалося увійти (HTTP {n}).',
      noConn: 'Немає з\'єднання з телефоном',
      connecting: 'З\'єднання…',
      capturing: 'Перехоплення йде',
      stopped: 'Перехоплення зупинене',
      paused: 'Оновлення на паузі',
      liveTitle: 'Наживо: список оновлюється, щойно з\'являються запити',
      logout: 'Вийти',
      exportBtn: 'Експорт',
      exportHar: 'Експорт HAR',
      harAll: 'Усі запити ({n})',
      harFiltered: 'Відфільтровані ({n})',
      harPreparing: 'Готую HAR…',
      harFailed: 'Не вдалося експортувати HAR',
      postmanNode: 'Експорт у Postman…',
      postmanTitle: 'Експорт у Postman',
      postmanName: 'Назва колекції',
      postmanPerEp: 'По одному запиту на ендпоінт',
      postmanPerEpHint: 'Ендпоінт це метод і шлях без параметрів; лишається останній виклик, його відповідь іде прикладом.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'Усі запити',
      postmanFilteredWhat: 'Відфільтровані запити',
      postmanPreparing: 'Готую колекцію Postman…',
      postmanFailed: 'Не вдалося експортувати в Postman',
      exportAction: 'Експортувати',
      cancel: 'Скасувати',
      theme_phone: 'Тема: як у телефоні',
      theme_auto: 'Тема: як у системі',
      theme_light: 'Тема: світла',
      theme_dark: 'Тема: темна',
      theme_warm: 'Тема: темна тепла',
      theme_dracula: 'Тема: Дракула',
      appearance: 'Вигляд: тема і мова',
      themeHead: 'Тема',
      themePhone: 'Як у телефоні',
      themeAuto: 'Як у системі',
      themeLight: 'Світла',
      themeDark: 'Темна',
      themeWarm: 'Темна тепла',
      themeDracula: 'Дракула',
      langHead: 'Мова',
      langAuto: 'Як у браузері',
      searchPh: 'Фільтр: метод, хост, шлях, статус, застосунок…',
      app: 'Застосунок',
      noApp: 'Невідомий застосунок',
      sentApp: 'Надіслані з HttpSapsan',
      treeTitle: 'Застосунки',
      treeSearch: 'Пошук застосунку, хоста, ендпоінту',
      treeCollapse: 'Згорнути все',
      treeExpandAll: 'Розгорнути все',
      treeNothing: 'Нічого не знайдено',
      treeWaiting: 'Застосунки з\'являться тут разом із трафіком',
      treeFilter: 'Показати лише це',
      treeUnfilter: 'Показати все',
      treeExpand: 'Розгорнути',
      treeFold: 'Згорнути',
      copyName: 'Копіювати назву',
      treeResize: 'Перетягніть, щоб змінити ширину дерева',
      moreActions: 'Інші дії',
      selectedN: 'вибрано: {n}',
      selectedWhat: 'Вибрані запити',
      clearBtn: 'Очистити всі запити',
      deleteShown: 'Видалити показані ({n})',
      deleteShownQ: 'Видалити {n}?',
      clearTitle: 'Очистити всі запити?',
      clearConfirm: 'Вони зникнуть і на телефоні. Закріплені лишаться.',
      clearAction: 'Очистити',
      cleared: 'Очищено',
      clearFailed: 'Не вдалося очистити (HTTP {n}).',
      deleteTitle: 'Видалити запити?',
      deleteConfirm: 'Буде видалено тут і на телефоні: {n}.',
      deleteAction: 'Видалити',
      deleteOne: 'Видалити',
      deleteN: 'Видалити ({n})',
      deleted: 'Видалено',
      deletedN: 'Видалено: {n}',
      deleteFailed: 'Не вдалося видалити (HTTP {n}).',
      wrapTitle: 'Переносити довгі рядки',
      indentN: 'Відступ {n}',
      indentTitle: 'Відступ JSON: 2 або 4 пробіли',
      highlightAll: 'Підсвітити все',
      graphqlQuery: 'Запит GraphQL',
      onlyDecrypted: 'Лише розшифровані',
      errors: 'Помилки',
      reset: 'Скинути',
      resetFilters: 'Скинути фільтри',
      shownOf: '{a} з {b}',
      colApp: 'Застосунок',
      colMethod: 'Метод',
      colStatus: 'Статус',
      colSize: 'Розмір',
      pinned: 'Закріплені',
      allRequests: 'Усі запити',
      waiting: 'Чекаю на трафік…',
      waitingHint: 'Запустіть перехоплення в HttpSapsan на телефоні: запити з\'являтимуться тут наживо.',
      noMatch: 'Нічого не знайдено за фільтром',
      noMatchHint: 'Фільтр приховує запитів: {n}.',
      newAbove: '↑ нових: {n}',
      notDecrypted: 'Не розшифровано',
      metaOnly: 'Лише метадані',
      certRejectedPinned: 'Застосунок відхилив сертифікат HttpSapsan{r}, хоча він у системному сховищі: найімовірніше, застосунок пінить сертифікати. Тепер хост іде без розшифрування, лише метадані.',
      handshakeDropped: 'Застосунок закрив з\'єднання під час TLS-рукостискання{r}, не відмовившись від сертифіката. Браузери часто так скасовують запити; якщо застосунок робитиме так і далі на цьому хості, хост піде без розшифрування.',
      certRejected: 'Застосунок не довіряє користувацькому сертифікату HttpSapsan{r}. З Android 7 більшість застосунків довіряють лише системним сертифікатам, якщо не дозволили користувацькі; деякі ще й пінять. Тепер хост іде без розшифрування, лише метадані.',
      certRejectedMissing: 'Застосунок відхилив сертифікат HttpSapsan{r}: його не встановлено на телефоні, тому йому не довіряє жоден застосунок. Встановіть його в HttpSapsan на телефоні. Тепер хост іде без розшифрування, лише метадані.',
      errUnreachable: 'Сервер недоступний:{r}',
      errUpstream: 'Помилка з\'єднання із сервером:{r}',
      errTimeout: 'Час з\'єднання вичерпано',
      icClientGone: "Застосунок перестав чекати, поки запит був утриманий; його не надіслано",
      icRepeatAborted: "Обірвано HttpSapsan: такий самий запит щойно обірвали",
      icStoppedBefore: "Захоплення зупинилося до утримання запиту; його не надіслано",
      icAborted: "Обірвано утриманням HttpSapsan: запит не надіслано",
      icStoppedHeld: "Захоплення зупинилося, поки запит був утриманий; його не надіслано",
      unitB: 'Б',
      unitKB: 'КБ',
      unitMB: 'МБ',
      unitMs: 'мс',
      unitS: 'с',
      tcpConn: 'TCP-з\'єднання',
      errShort: 'ERR',
      selectHint: 'Виберіть запит, щоб побачити деталі',
      keysSelect: 'вибір',
      keysOpen: 'відкрити',
      keysSearch: 'пошук',
      tabRequest: 'Запит',
      tabResponse: 'Відповідь',
      tabFrames: 'Кадри',
      copyUrl: 'Копіювати URL',
      copyCurl: 'Копіювати як cURL',
      exportOne: 'Експорт HAR',
      close: 'Закрити',
      gone: 'Цього запиту на телефоні вже немає.',
      unavailable: 'Функція недоступна: HttpSapsan на телефоні її ще не підтримує. Оновіть застосунок.',
      loadFailed: 'Не вдалося завантажити: {e}',
      loading: 'Завантаження…',
      connection: 'З\'єднання',
      noTls: 'без TLS',
      clientAddr: 'Клієнт {a}',
      serverAddr: 'Сервер {a}',
      kTiming: 'Час кроків',
      timeSend: 'Надсилання',
      timeWait: 'Очікування',
      timeReceive: 'Отримання',
      connReused: 'З\'єднання вже було відкрите',
      started: 'Початок',
      duration: 'Тривалість',
      sentBytes: 'Надіслано: {n} B',
      receivedBytes: 'Отримано: {n} B',
      error: 'Помилка',
      pinnedYes: 'Закріплено',
      st_active: 'Виконується',
      st_done: 'Завершено',
      st_error: 'Помилка',
      c1xx: 'Інформаційна відповідь',
      c2xx: 'Успіх',
      c3xx: 'Перенаправлення',
      c4xx: 'Помилка клієнта',
      c5xx: 'Помилка сервера',
      requestLine: 'Рядок запиту',
      query: 'Параметри запиту',
      headers: 'Заголовки',
      cookies: 'Cookie',
      body: 'Тіло',
      noHeaders: 'Заголовків немає',
      noResponse: 'Відповіді ще немає',
      ndTunnel: 'Це TLS-з\'єднання пройшло без розшифрування, тому заголовків і тіла не видно, лише метадані. Зазвичай застосунок не довіряє користувацькому сертифікату; також він може пінити сертифікати, або хост у списку пропуску.',
      ndTunnelPinned: 'Це TLS-з\'єднання пройшло без розшифрування, тому заголовків і тіла не видно, лише метадані. Сертифікат у системному сховищі, тож, найімовірніше, застосунок пінить сертифікати, або хост у списку пропуску.',
      ndTunnelMissing: 'Це TLS-з\'єднання пройшло без розшифрування, тому заголовків і тіла не видно, лише метадані. Сертифікат HttpSapsan не встановлено на телефоні, тому застосунки йому не довіряють; також хост може бути у списку пропуску.',
      ndTls: 'З\'єднання розшифровано, але це не HTTP, тому заголовків немає.',
      ndTcp: 'Це звичайне TCP-з\'єднання, не HTTP: записано лише обсяг даних.',
      m_format: 'Формат',
      m_tree: 'Дерево',
      m_text: 'Текст',
      m_hex: 'Hex',
      m_image: 'Зображення',
      m_proto: 'Protobuf',
      pbGuessed: 'Content-Type не protobuf: тіло розібрано як protobuf, бо воно таким розбирається.',
      pbNoSchema: 'Без схеми: лише номери полів і типи кодування.',
      pbMessage: 'Повідомлення {n}',
      pbFields: 'полів: {n}',
      pbTrailers: 'Трейлери',
      pbCompressed: 'стиснуто, не вдалося розпакувати',
      pbFlag: 'protobuf',
      growing: 'ще надходить',
      growingTitle: 'Відповідь ще надходить: поки що {n}. Оновіть, щоб побачити решту.',
      refreshBody: 'Оновити',
      decoded: 'розпаковано',
      truncated: 'обрізано',
      decodedTitle: 'Розпаковано з Content-Encoding',
      truncatedTitle: 'Телефон зберіг лише початок цього тіла',
      emptyBody: 'Тіло порожнє',
      searchBody: 'Пошук у тілі',
      prevMatch: 'Попередній збіг (Shift+Enter)',
      nextMatch: 'Наступний збіг (Enter)',
      hitsMore: 'ще {n} у непоказаному',
      copyBody: 'Копіювати тіло',
      m_parts: 'Частини',
      saveBody: 'Зберегти тіло як файл',
      savePart: 'Зберегти цю частину',
      saveTrunc: 'Збережено лише початок: телефон зберіг частину цього тіла',
      noParts: 'Не вдалося знайти частини цього multipart-тіла',
      moreBytes: '… ще {n} байт',
      moreItems: '… ще {n}',
      bigPlain: 'Тіло велике, тож показано без підсвітки.',
      imageFailed: 'Не вдалося показати зображення',
      items: 'елементів: {n}',
      keys: 'ключів: {n}',
      frames: 'Кадрів: {n}',
      lastFrames: 'показано останні {n}',
      noFrames: 'Кадрів ще немає',
      copied: 'Скопійовано',
      curlBodyFile: 'cURL скопійовано. Двійкове тіло збережіть окремо у файл body.bin',
      copyFailed: 'Не вдалося скопіювати',
      curlNone: 'Для цього запиту cURL немає',
      // Request editor
      newRequest: 'Новий запит',
      paneDetails: 'Деталі',
      noDrafts: 'Чернеток немає',
      replay: 'Повторити',
      replayTitle: 'Надіслати цей запит ще раз без змін',
      clone: 'Клонувати',
      copyPrefix: 'Копія',
      closeDraft: 'Закрити чернетку',
      tooManyDrafts: 'Спершу видаліть зайві запити в розділі «Чернетки» (не більше 50).',
      methodLabel: 'Метод',
      customMethod: 'Свій…',
      methodPh: 'МЕТОД',
      send: 'Надіслати',
      sending: 'Надсилаю…',
      sentAs: 'Надіслано, запит #{n}',
      openSent: 'Відкрити',
      http1Only: 'Лише HTTP/1.1',
      http1Title: 'Не пропонувати серверу HTTP/2',
      addParam: 'Додати параметр',
      addHeader: 'Додати заголовок',
      addField: 'Додати поле',
      hName: 'Назва',
      hValue: 'Значення',
      hKey: 'Ключ',
      hOn: 'Надсилати цей заголовок',
      remove: 'Видалити',
      b_none: 'Немає',
      b_text: 'Текст',
      b_json: 'JSON',
      b_form: 'Форма',
      noBody: 'Запит без тіла',
      formatJson: 'Форматувати',
      jsonError: 'JSON з помилкою: {e}',
      jsonJump: ' (натисніть, щоб перейти)',
      noCt: 'Заголовка Content-Type немає.',
      addCt: 'Додати {v}',
      binBody: 'Двійкове тіло, {n} байт (не редагується)',
      binSent: 'Надсилається як є.',
      dropBody: 'Прибрати тіло',
      b_mp: 'Форма (multipart)',
      pickFile: 'Вибрати файл',
      pickFileTitle: 'Надіслати файл як тіло; його можна й перетягнути сюди',
      fileTooBig: 'Файл завеликий: ліміт {n}.',
      fileReadErr: 'Не вдалося прочитати файл.',
      fileBody: 'Файл {f}, {n} байт',
      asText: 'Редагувати як текст',
      addTextField: 'Додати текстове поле',
      addFileField: 'Додати файлове поле',
      replaceFile: 'Замінити',
      noFileName: 'без імені файлу',
      mpAuto: 'Заголовок Content-Type з boundary ставиться автоматично.',
      mpEmpty: 'Полів немає. Додайте текстове чи файлове поле або перетягніть файли сюди.',
      lostBody: 'Тіло ({n} байт) завелике, щоб зберегтися після перезавантаження сторінки.',
      bodyTrunc: 'Телефон зберіг лише початок перехопленого тіла: його буде надіслано обрізаним.',
      crlf: 'CRLF',
      crlfTitle: 'Надсилати переноси рядків як \\r\\n (потрібно для multipart)',
      hostDiff: 'Заголовок Host ({h}) не збігається з хостом в URL ({u}).',
      clAuto: 'Content-Length телефон ставить сам за тілом.',
      hasCtrl: 'Містить невидимі або керівні символи:',
      badMethod: 'Метод може містити лише латинські літери.',
      badUrl: 'URL має починатися з http:// або https:// і містити хост.',
      badUrlSpace: 'URL містить пробіл або керівний символ. Закодуйте його: пробіл це %20.',
      badHost: 'Адреса неправильна: перевірте хост і порт.',
      varsNeedColl: 'Змінні в подвійних дужках працюють лише в запитах колекції.',
      hostH2: 'Через HTTP/2 телефон бере хост з URL (:authority), тож цей заголовок Host не піде. Позначте «Лише HTTP/1.1», щоб надіслати його.',
      sendFailed: 'Не вдалося надіслати: {e}',
      sendBad: 'Телефон відхилив запит: перевірте метод і URL.',
      sendTooBig: 'Запит завеликий (понад 48 МБ).',
      sendForbidden: 'Відмовлено (HTTP 403): відкрийте сторінку за адресою, яку показує HttpSapsan.',
      sendHttp: 'Не вдалося надіслати (HTTP {n}).',
      replaying: 'Надсилається…',
      sentChip: 'Надіслані',
      typeAll: 'Усі',
      ft_text: 'Текст',
      ft_image: 'Картинки',
      ft_media: 'Медіа',
      ft_binary: 'Бінарні',
      colType: 'Тип',
      kServer: 'Сервер',
      tlsYes: 'так',
      // Intercept (held requests).
      icInd: { one: 'Режим утримання · {n}', few: 'Режим утримання · {n}', many: 'Режим утримання · {n}', other: 'Режим утримання · {n}' },
      auto_forward: 'пропустити без змін',
      auto_synthetic: 'відкинути з 502',
      auto_abort: 'обірвати з\'єднання',
      heldHead: 'Утримано',
      heldHint: 'Натисніть на запит, щоб змінити його перед відправленням',
      notifyBtn: 'Сповіщення',
      notifyTitle: 'Показувати системне сповіщення, коли запит утримано, а ця вкладка у фоні',
      notifyGranted: 'Сповіщення ввімкнено.',
      notifyDenied: 'Сповіщення для цієї сторінки заблоковано в налаштуваннях браузера.',
      rulesBtn: 'Правила',
      rulesTitle: 'Правила утримання (лише перегляд: змінюються на телефоні)',
      forwardAll: 'Пропустити все',
      forwardAllTitle: 'Відправити всі утримані запити без змін',
      heldForward: 'Пропустити',
      heldDrop: 'Відкинути',
      heldForwardTitle: 'Відправити далі без змін',
      heldDropTitle: 'Відповісти застосунку 502 Bad Gateway; сервер нічого не отримає',
      heldOpenTitle: 'Відкрити в редакторі, щоб змінити',
      secLeft: '{s} с',
      autoIn_forward: 'пропуск через {s} с',
      autoIn_synthetic: 'відмова через {s} с',
      autoIn_abort: 'обрив через {s} с',
      o_forwarded: 'пропущено',
      o_modified: 'пропущено зі змінами',
      o_synthetic: 'відкинуто (відповідь {n})',
      o_aborted: 'з\'єднання обірвано',
      o_autoForwarded: 'пропущено таймером',
      o_autoSynthetic: 'відкинуто таймером (відповідь {n})',
      o_autoAborted: 'обірвано таймером',
      o_clientGone: 'застосунок перестав чекати',
      o_released: 'відпущено без змін',
      o_notHeld: 'не утримано',
      o_repeatDropped: 'відкинуто як повтор',
      decidedPhone: 'Уже вирішено на телефоні: {o}.',
      decidedWeb: 'Уже вирішено в іншій вкладці: {o}.',
      decidedSystem: 'Уже вирішено: {o}.',
      decidedReleased: 'Відпущено без змін: режим утримання вимкнули або запит видалили на телефоні.',
      heldSentUnchanged: 'Пропущено без змін: ваші правки не надіслано. Вони лишаються тут, їх можна надіслати копією.',
      clientGone: 'Застосунок уже не чекає відповіді, тож запит не відправлено.',
      heldNoLonger: 'Запит уже не утримується.',
      notHeldBecause: 'не утримано: {r}',
      nh_no_observer: 'ніхто не дивився',
      nh_queue_full: 'забагато утриманих одночасно',
      nh_app_host_full: 'забагато утриманих для цього застосунку й хоста',
      nh_bytes_full: 'утримані тіла зайняли всю відведену пам\'ять',
      nh_body_too_large: 'тіло більше за ліміт',
      nh_body_unbounded: 'у тіла немає відомого кінця',
      nh_body_slow: 'тіло надходило надто повільно',
      nh_excluded: 'такий тип не утримується (gRPC, SSE, CONNECT)',
      by_phone: 'на телефоні',
      by_web: 'з вебу',
      by_timer: 'таймером',
      by_system: 'самим HttpSapsan',
      heldFor: 'утримано {d}',
      notifHeld: 'Запит утримано',
      rulesHead: 'Правила утримання',
      rulesNone: 'Правил ще немає: нічого не утримується.',
      ruleUnknownApp: 'невідомий застосунок',
      ruleHold: 'Утримувати',
      ruleSkip: 'Пропускати',
      ruleAnyMethod: 'будь-який метод',
      ruleAnyHost: 'будь-який хост',
      ruleAnyApp: 'будь-який застосунок',
      ruleHttpsOnly: 'лише HTTPS',
      ruleOff: 'вимкнено',
      icTimer: 'Таймер {s} с, потім: {a}',
      icQuic: 'QUIC заблоковано, поки режим утримання ввімкнений: застосунки переходять на TCP.',
      icNoQuic: 'QUIC не заблоковано: запити через HTTP/3 проходять без утримання.',
      icReadOnly: 'Правила змінюються на телефоні.',
      icSwitch: 'Режим утримання',
      releasedN: 'Пропущено: {n}',
      heldDone: 'Готово',
      heldInvalid: 'Телефон не прийняв зміну: {e}',
      heldTab: 'Утримано',
      heldHostFixed: 'Змінити можна лише шлях і query: схема, хост і порт лишаються як були.',
      modForward: 'Змінити й пропустити',
      modForwardTitle: 'Відправити далі зі змінами, зробленими тут',
      drop502: 'Відкинути (502)',
      dropAbort: 'Обірвати з\'єднання',
      extend15: '+15 с',
      extendTitle: 'Утримати ще 15 с. Застосунки на OkHttp зазвичай здаються приблизно за 7 с очікування, хоч би що показував таймер.',
      sendCopy: 'Надіслати копію',
      sendCopyTitle: 'Надсилає те, що зараз у редакторі, як новий запит з телефона',
      stHeld: 'пауза',
      openHeld: 'Відкрити в редакторі',
      kIntercept: 'Утримання',
      origRequest: 'Початковий запит (до зміни)',
      // Mocks and rewrites.
      mkBtn: 'Моки',
      mkBtnTitle: 'Моки й переписування: відповідати замість сервера, змінювати запити й відповіді',
      mkTitle: 'Моки й переписування',
      mkInd: { one: 'Моки: {n} правило', few: 'Моки: {n} правила', many: 'Моки: {n} правил', other: 'Моки: {n} правила' },
      mkIndTitle: 'Правила моків увімкнені й змінюють живий трафік. Натисніть, щоб переглянути.',
      mkChip: 'Моки',
      mkEnabled: 'Моки ввімкнено',
      mkEnabledTitle: 'Перемикач для всіх правил. На відміну від утримання, моки не вимикаються, коли захоплення починається знову.',
      mkStateOn: 'діють',
      mkStateIdle: 'жодне правило не ввімкнене',
      mkStateOff: 'вимкнено',
      mkNew: 'Нове правило',
      mkNewRule: 'Нове правило',
      mkUnsaved: 'не збережено',
      mkImport: 'Імпорт',
      mkImportAdd: 'Імпортувати й додати до правил',
      mkImportReplace: 'Імпортувати замість усіх правил',
      mkExport: 'Експортувати в JSON',
      mkEmpty: 'Правил ще немає. Створіть нове або відкрийте запит і виберіть у його меню «Створити мок із цієї відповіді».',
      mkNoSel: 'Виберіть правило зліва',
      mkOrderHint: 'Порядок важливий: для кожного виду змін діє перше ввімкнене правило, що збіглося.',
      mkNotHere: 'Правила не діють на трафік самого HttpSapsan, на хости в обході (там немає розшифрування), на рукостискання WebSocket і CONNECT. Поки моки ввімкнені, QUIC заблоковано, тож застосунки переходять на TCP.',
      mkRuleOn: 'Правило ввімкнене',
      mkUp: 'Вище',
      mkDown: 'Нижче',
      mkHitsTitle: 'Спрацювань: {n}. Востаннє: {t}.',
      mkHitsNever: 'Ще не спрацьовувало.',
      mkShadowed: 'Не діє: на ці самі запити раніше спрацьовує «{r}»',
      mkShadowedMock: 'Не діє: на ці запити відповідає мок «{r}»',
      mkBypass: 'У деяких або всіх застосунках ці хости йдуть без розшифрування (обхід), тож правило там не діє: {h}',
      mkName: 'Назва',
      mkNamePh: 'Необов\'язково: показується в списку',
      mkAction: 'Що робить',
      act_mock: 'Підмінити відповідь',
      act_rewriteResponse: 'Переписати відповідь',
      act_rewriteRequest: 'Переписати запит',
      actShort_mock: 'Мок',
      actShort_rewriteResponse: 'Відповідь',
      actShort_rewriteRequest: 'Запит',
      actHint_mock: 'HttpSapsan відповідає сам, сервер не викликається. Правило утримання все одно спершу затримує запит.',
      actHint_rewriteResponse: 'Запит іде на сервер, а його відповідь змінюється на зворотному шляху.',
      actHint_rewriteRequest: 'Запит змінюється до відправлення на сервер. Утримання й інші правила бачать уже змінений запит.',
      mkMatch: 'Які запити',
      mkHosts: 'Хости',
      mkHostsPh: 'api.example.com, *.example.com (порожньо: будь-який хост)',
      mkMethods: 'Методи',
      mkMethodsPh: 'GET, POST (порожньо: будь-який)',
      mkPath: 'Шлях',
      mkPathPrefix: 'починається з',
      mkPathGlob: 'маска з *',
      mkPathPh: '/v1/users (порожньо: будь-який шлях)',
      mkQuery: 'Query-параметр',
      mkQueryName: 'Назва',
      mkQueryValue: 'Значення (порожньо: будь-яке, можна *)',
      mkApps: 'Застосунки',
      mkAppsPh: 'назви пакетів (порожньо: будь-який застосунок; ? для трафіку без застосунку)',
      mkAppsSeen: 'Додати застосунок із захоплення',
      mkAppsNone: 'У захопленні ще немає застосунків.',
      mkResponse: 'Відповідь',
      mkRequest: 'Запит',
      mkStatus: 'Статус',
      mkStatusKeep: 'без змін',
      mkStatusMockHint: 'Від 200 до 599; порожньо означає 200.',
      mkStatusHint: 'Від 200 до 599; порожньо лишає статус сервера.',
      mkHeadersHint: 'Content-Length ставить HttpSapsan. Content-Type визначається за текстом або файлом, якщо його не задано тут.',
      mkHeaderOps: 'Зміни заголовків',
      mkOp: 'Зміна',
      op_set: 'Замінити',
      op_add: 'Додати',
      op_remove: 'Прибрати',
      mkAddChange: 'Додати зміну',
      mkHeaderOpsHint: '«Замінити» ставить одне значення замість усіх заголовків з цією назвою, «Додати» додає ще один, «Прибрати» видаляє їх. Content-Length, Transfer-Encoding і hop-by-hop заголовки ставить HttpSapsan.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding і hop-by-hop заголовки змінити не можна.',
      mkMethod: 'Метод',
      mkMethodKeep: 'без змін',
      mkNewPath: 'Новий шлях',
      mkNewPathPh: '/v2/users (без query; порожньо: без змін)',
      mkQueryOps: 'Зміни query-параметрів',
      mkAddParam: 'Додати параметр',
      bk_keep: 'Без змін',
      bk_empty: 'Порожнє',
      bk_inline: 'Текст',
      bk_file: 'Файл',
      bk_findReplace: 'Знайти й замінити',
      mkBodyEmpty: 'Відповідь без тіла.',
      mkBodyKeep: 'Тіло йде як є.',
      mkInlineSize: '{s} з {n}',
      mkInlineOver: 'Понад {n}: збережіть як файл.',
      mkToFile: 'Зберегти як файл',
      mkInlineHint: 'Надсилається як текст у UTF-8. Для двійкових даних і тіл понад 1 МБ використовуйте файл.',
      mkWholeHint: 'Замінює все тіло. Стиснута відповідь іде нестиснутою.',
      mkBinary: 'Двійкове тіло, {n}',
      mkReplaceText: 'Усі правила на телефоні буде замінено правилами з файлу, а файли тіл видалених правил буде видалено.',
      mkBinToText: 'Замінити текстом',
      mkPick: 'Вибрати файл',
      mkPickOther: 'Вибрати інший файл',
      mkDrop: 'або перетягніть його сюди (до {n})',
      mkUploading: 'Завантаження: {p}%',
      mkUploadFail: 'Не вдалося завантажити файл: {e}',
      mkFileTooBig: 'Файл більший за {n}.',
      mkNoSpace: 'Файли тіл на телефоні вже займають {n}: спершу видаліть кілька правил.',
      mkFileHint: 'Надсилається зі сховища телефона частинами, цілим у пам\'ять не читається. Content-Type і Content-Length беруться з файлу, якщо їх не задано вище.',
      mkUseFileType: 'Взяти тип із файлу: {type}',
      mkFileReqHint: 'Надсилається зі сховища телефона замість тіла запиту.',
      mkFind: 'Знайти',
      mkReplace: 'Замінити на',
      mkRegex: 'Регулярний вираз',
      mkIgnoreCase: 'Без урахування регістру',
      mkAddPair: 'Додати пару',
      mkFrHint: 'Стиснуті тіла розпаковуються й ідуть нестиснутими. Тіла понад {n} і потоки (gRPC, SSE) проходять без змін. У регулярному виразі $1 вставляє першу групу.',
      mkDelay: 'Затримка',
      mkDelayL: 'Затримка перед відповіддю, секунди',
      mkDelayHint: 'Від 0 до {n} с. Працює з будь-яким видом правила.',
      mkSave: 'Зберегти',
      mkSaved: 'Збережено на телефоні.',
      mkRuleGone: 'Це правило видалено на телефоні. Збереження створить його знову.',
      mkRevert: 'Скасувати зміни',
      mkDelete: 'Видалити правило',
      mkDelTitle: 'Видалити правило?',
      mkDelText: 'Правило «{n}» буде видалено з телефона.',
      mkDelFile: 'Його файл тіла {f} теж видаляється, і повернути його не вийде.',
      mkDiscardTitle: 'Відкинути зміни?',
      mkDiscardText: 'У правилі в редакторі є незбережені зміни.',
      mkDiscard: 'Відкинути',
      mkReplaceTitle: 'Замінити всі правила?',
      mkReplaceOk: 'Замінити',
      mkImported: 'Імпортовано правил: {n}.',
      mkMissing: 'Вимкнено, доки знову не вибрано файл тіла: {ids}.',
      mkImportBad: 'Не вдалося імпортувати: {e}',
      mkErrRule: 'Правило #{n}: {e}',
      mkFromFlow: 'Створити мок із цієї відповіді',
      mkFromReq: 'Створити мок',
      mkFromFlowNo: 'Не вдалося створити мок: {e}',
      tagMock: 'Мок',
      tagRewritten: 'Переписано',
      tagMockTitle: 'Відповів мок за правилом #{n}: сервер не викликався',
      tagReqTitle: 'Запит переписано правилом #{n}',
      tagRespTitle: 'Відповідь переписано правилом #{n}',
      kMock: 'Моки',
      tr_request: 'запит переписано (#{n})',
      tr_mock: 'відповів мок (#{n})',
      tr_response: 'відповідь переписано (#{n})',
      tr_body: 'тіло змінено',
      tr_delay: 'затримка {d}',
      tr_skipped: 'правило #{n} пропущено: {r}',
      sk_body_too_large: 'тіло більше за ліміт для змін',
      sk_body_slow: 'тіло надходило надто повільно',
      sk_streaming: 'це потік (gRPC, SSE)',
      sk_undecodable: 'тіло не вдалося розпакувати',
      sk_file_missing: 'файлу тіла немає',
      sk_bad_url: 'не вдалося скласти нову адресу',
      sk_client_body: 'не вдалося прочитати тіло від застосунку',
      origReqMock: 'Запит до зміни правилом #{n}',
      origRespMock: 'Відповідь до зміни правилом #{n}',
      mkSameBody: 'без змін',
      mkBodyNotKept: 'змінено (оригінал не зберігається)',
      me_name: 'назва довша за 200 символів',
      me_delay: 'затримка має бути від 0 до 60 с',
      me_status: 'статус має бути числом від 200 до 599',
      me_notHeader: '{h} не є заголовком',
      me_headerName: 'неправильна назва заголовка {h}',
      me_locked: '{h} змінити не можна: його ставить HttpSapsan',
      me_headerValue: 'значення заголовка {h} містить перенесення рядка або недозволений символ',
      me_method: 'неправильний метод {m}',
      me_newPath: 'новий шлях має починатися з / і не містити query, пробілів, лапок, фігурних дужок, < > [ ] | \\ ^ ` і керівних символів (закодуйте їх через %)',
      me_hostInvalid: 'це не хост: {h}. Введіть ім\'я на зразок api.example.com, без https:// і шляху; порт після двокрапки',
      me_pathStar: '«Починається з» порівнює текст як є, разом із *. Для маски виберіть «Маска з *»',
      me_replaceLong: 'текст для пошуку чи заміни довший за 64 КБ',
      me_inlineTotal: 'текстові тіла всіх правил разом займають понад {n} МБ: збережіть великі як файли',
      me_queryParam: 'query-параметр містить керівні символи або задовгий',
      me_inline: 'текстове тіло не більше 1 МБ: використайте файл',
      me_noFile: 'файл тіла не вибрано',
      me_fileMissing: 'файлу тіла немає: виберіть його знову',
      me_fileBig: 'файл тіла більший за 100 МБ',
      me_frMock: 'мок відповідає цілим тілом, а «Знайти й замінити» призначене для переписування',
      me_frPairs: 'для «Знайти й замінити» потрібно від 1 до {n} пар',
      me_frEmpty: 'поле «Знайти» порожнє',
      me_regex: 'неправильний регулярний вираз: {e}',
      me_maxRules: 'не більше {n} правил',
      me_notJson: 'це не JSON-файл',
      ff_noResp: 'у запиту немає відповіді',
      ff_active: 'відповідь ще не завершилася',
      ff_cut: 'телефон зберіг лише початок тіла, тож скопіювати його повністю не можна',
      ff_undecodable: 'тіло відповіді не вдалося розпакувати',
      // Counted texts: the forms of the language by Intl.PluralRules (one, few, many, other).
      requestsN: { one: '{n} запит', few: '{n} запити', many: '{n} запитів', other: '{n} запиту' },
      shownRequestsN: { one: '{n} показаний запит', few: '{n} показані запити', many: '{n} показаних запитів', other: '{n} показаного запиту' },
      navTraffic: 'Трафік',
      navColls: 'Колекції',
      navDrafts: 'Чернетки',
      segRequests: 'Запити',
      tabParams: 'Параметри',
      keysSend: 'надіслати',
      closeTab: 'Закрити вкладку',
      closeOthers: 'Закрити інші вкладки',
      changedMark: 'Змінено',
      changedKept: 'Змінено, оригінал збережено',
      changedSaved: 'Змінено, не збережено',
      revert: 'Повернути',
      keptDraft: 'Збережено в чернетках',
      draftsHint: 'Тут лишаються запити, які ви написали або змінили, поки відкрита вкладка браузера.',
      respEmpty: 'Відповідь з’явиться тут після надсилання запиту',
      layCol: 'Одне під одним',
      layRow: 'Поруч',
      layNarrow: 'Замало місця: розширте вікно',
      modeEdit: 'Редагувати',
      modeView: 'Перегляд',
      addCookie: 'Додати cookie',
      heldNone: 'Зараз нічого не утримується',
      heldOff: 'Утримання вимкнено',
      coNew: 'Нова колекція',
      coImport: 'Імпорт',
      coExport: 'Експорт для Postman',
      coSearch: 'Пошук у колекціях',
      coEmpty: 'Колекцій ще немає',
      coEmptyHint: 'Зберігайте сюди запити з трафіку або перетягніть файл колекції Postman. Колекції зберігаються на телефоні.',
      coNewFolder: 'Нова папка',
      coRename: 'Перейменувати',
      coVars: 'Змінні',
      coVarsHint: 'У запиті їх можна вставити як {{name}}.',
      coAddVar: 'Додати змінну',
      coVarsPick: 'Позначене стане змінними колекції «{name}». Значення вже взято із запитів.',
      coVarsNone: 'Без змінних',
      coVarInUrl: '{name} у URL',
      coVarUpdate: 'оновиться',
      coVarsN: 'змінних: {n}',
      coVarTaken: 'Така назва вже є',
      coExportTitle: 'Експортувати й значення?',
      coExportText: 'У змінних можуть бути токени й ключі. Те, що записано в самих запитах, піде у файл як є.',
      coExportWith: 'Зі значеннями',
      coCreate: 'Створити',
      coDelQ: 'Видалити «{c}»?',
      coDelColl: 'Колекцію буде видалено з телефона: {n}. Скасувати це не можна.',
      coDelItem: 'Буде видалено з колекції на телефоні разом з усім, що всередині. Скасувати це не можна.',
      coImported: 'Імпортовано «{c}»: {n}',
      coFailed: 'Телефон відмовив: {e}',
      coSaveTo: 'Зберегти в колекцію',
      coSaveTitle: 'Зберегти в колекцію',
      coReqName: 'Назва запиту',
      coWhich: 'Колекція',
      coNewOpt: 'Нова колекція…',
      coAdded: 'Додано до «{c}»: {n}',
      coSame: 'уже були: {n}',
      coNoBody: 'без повного тіла: {n}',
      coNothing: 'Тут немає HTTP-запитів для збереження',
      coSaved: 'Збережено',
      coAuth: 'Авторизація: {a}',
      coNoValue: 'Немає значення для: {v}. Задайте його у змінних колекції.',
      coErrTooMany: 'Колекцій може бути не більше {n}. Спершу видаліть якусь.',
      coErrTooLarge: 'Колекція може займати не більше {n} МБ.',
      coErrTooManyItems: 'У колекції може бути не більше {n} папок і запитів.',
      coErrGone: 'Цієї колекції вже немає.',
      coErrItemGone: 'Цього елемента в колекції вже немає.',
      coErrVarName: 'У назві не може бути фігурних дужок',
      coErrFormat: 'Це не колекція Postman формату v2.1 або v2.0.',
      coErrComplex: 'Файл колекції пошкоджено або він надто складний.',
      coErrStorage: 'Не вдалося записати в пам\'ять телефона. Перевірте, чи є вільне місце.',
      coErrNotJson: 'Це не файл колекції (потрібен JSON).',
      coVarDelText: 'Запити, які без неї не надішлються: {n}',
      coChanged: 'Замінити запит на телефоні?',
      coChangedText: 'Його змінили після того, як ця вкладка його прочитала. Збереження поставить на його місце те, що в цій вкладці.',
      coFiles: 'Файли в колекції Postman не зберігаються: виберіть їх знову перед надсиланням.',
      navFinds: 'Знахідки',
      navSteps: 'Кроки',
      stepsEmptyText: 'На телефоні увімкніть знімки екрана на «Огляді», натисніть «Старт» і користуйтеся застосунком. Кожен крок покаже екран і запити того моменту.',
      stepsEmptyTitle: 'Кроків ще немає',
      stepN: 'Крок {n}',
      stepBefore: 'До',
      stepAfter: 'Після',
      stepBackgroundN: 'У фоні: {n}',
      pictureProtected: 'Застосунок не дозволяє знімати цей екран',
      pictureHidden: 'Застосунку не було на екрані',
      pictureStopped: 'Знімання вже зупинилося',
      pictureGone: 'Видалено, щоб звільнити місце',
      stepOnScreen: 'Що було на екрані',
      stepsSelectedN: 'Вибрано: {n}',
      stepsSelectAll: 'Вибрати всі',
      stepsDeleteTitle: { one: 'Видалити {n} крок?', few: 'Видалити {n} кроки?', many: 'Видалити {n} кроків?', other: 'Видалити {n} кроку?' },
      stepsDeleteText: 'Знімки теж видаляться. Запити лишаться у списку.',
      report: 'Звіт',
      reportReview: 'У звіт потрапить усе, що видно на знімках. Замалюйте те, чого не мають бачити інші, або приберіть знімок.',
      reportHide: 'Сховати токени й паролі',
      reportHideOn: 'Імена, адреси та інші особисті дані в запитах лишаться як є.',
      reportHideOff: 'Хто відкриє звіт, побачить токени й паролі та зможе потрапити в акаунт.',
      reportBodies: 'Тіла запитів і відповідей',
      reportPaint: 'Замалювати',
      reportTakeOut: 'Прибрати знімок',
      reportPutBack: 'Повернути',
      reportTakenOut: 'Знімок прибрано',
      reportSave: 'Зберегти',
      reportHidden: 'сховано',
      reportMessages: 'Повідомлення',
      goBack: 'Назад',
      goOn: 'Далі',
      reportCut: 'Показано лише початок, усього {size}',
      reportNoteHidden: 'Токени, паролі та cookie сховано. Однаковий номер означає те саме значення.',
      reportNoteTime: 'Знімки й запити зіставлено лише за часом: немає певності, що їх надіслав саме цей екран.',
      choose: 'Вибрати',
      undo: 'Повернути',
      done: 'Готово',
      reportPaintHint: 'Обведіть прямокутником те, чого не мають бачити інші.',
      reportTooBig: 'Звіт завеликий. Виберіть менше кроків.',
      findingsOff: 'Пошук знахідок вимкнено в налаштуваннях застосунку.',
      findings: 'Знахідки безпеки',
      findingsNone: 'Нічого не знайдено',
      findingsNoneText: 'Тут з\'являться витоки й слабкі місця з перехоплених запитів.',
      findingsSaveFalse: 'Зберегти хибні у файл',
      findingsNoFalse: 'Хибних знахідок ще немає',
      findingsOpen: 'Відкриті',
      findingsConfirmed: 'Підтверджені',
      findingsNoOpen: 'Відкритих знахідок немає',
      findingsNoOpenText: 'Нові з\'являться тут.',
      findingsNoConfirmed: 'Підтверджених знахідок ще немає',
      findingsNoConfirmedText: 'Відкрийте знахідку й натисніть «Підтверджено», якщо вада справжня.',
      findingsNoFalseText: 'Відкрийте знахідку й натисніть «Хибна», якщо вади немає.',
      findingCheck: 'перевірити',
      findingConfirmed: 'Підтверджено',
      findingFalse: 'Хибна',
      findingsFalse: 'Хибні',
      findingWhy: 'Чим це загрожує',
      endpointsN: 'Ендпоінти ({n})',
      findingFix: 'Як виправити',
      findingRequests: 'Запити з цією знахідкою',
      findingSave: 'Зберегти',
      findingSaved: 'Збережено',
      findingSavedText: 'Збережено разом із запитом. Знахідка залишиться у «Збережених знахідках», навіть якщо видалити трафік.',
      findingsSaved: 'Збережені знахідки',
      findingUnsaveTitle: 'Видалити збережену знахідку?',
      findingUnsaveText: 'Разом із нею видаляться збережені запити.',
      findingsSavedNone: 'Збережених знахідок немає',
      findingsSavedNoneText: 'Відкрийте знахідку й натисніть «Зберегти». Вона залишиться тут, навіть якщо зникне її запит, хост чи застосунок.',
      findingRequestHeader: 'Заголовок запиту',
      findingResponseHeader: 'Заголовок відповіді',
      riskHigh: 'Високий',
      riskMedium: 'Середній',
      riskLow: 'Низький',
      findingsHigh: 'Високі',
      findingsMedium: 'Середні',
      findingsLow: 'Низькі',
      bodyHint: 'Тіло запиту',
      mockResponseBodyHint: 'Тіло відповіді',
      showValue: 'Показати значення',
      hideValue: 'Сховати значення',
      fdSecretSent: 'Застосунок надсилає секретний ключ {name}',
      fdSecretAnswer: 'Секретний ключ {name} у відповіді',
      fdSecretWhy: 'Хто побачить цей трафік, зможе взяти ключ і діяти від імені сервісу: читати його дані чи витрачати його гроші.',
      fdSecretFix: 'Відкличте ключ, випустіть новий і тримайте його лише на сервері.',
      fdTokenElsewhere: 'Токен {host} іде на інший сайт',
      fdTokenElsewhereWhy: 'Хто отримає токен, зможе увійти як користувач.',
      fdTokenElsewhereFix: 'Надсилайте токен лише серверу, який його видав.',
      fdPasswordUrl: 'Пароль в адресі',
      fdPasswordUrlWhy: 'Адреси лишаються в журналах сервера, а разом з ними й пароль.',
      fdPasswordUrlFix: 'Надсилайте пароль у тілі запиту POST.',
      fdTokenUrl: 'Токен доступу в адресі',
      fdTokenUrlWhy: 'Адреси лишаються в журналах та історії. Хто прочитає їх там, потрапить в акаунт.',
      fdTokenUrlFix: 'Надсилайте токен у заголовку Authorization.',
      fdCleartextLogin: 'Вхід без шифрування',
      fdCleartextLoginWhy: 'Будь-хто в тій самій мережі Wi-Fi бачить пароль чи сесію і може увійти як користувач.',
      fdCleartext: 'Запити без шифрування',
      fdCleartextWhy: 'Будь-хто в тій самій мережі Wi-Fi може їх читати й змінювати.',
      fdPersonalClear: 'Особисті дані без шифрування',
      fdPersonalClearWhy: 'Будь-хто в тій самій мережі Wi-Fi може прочитати телефон, ім\'я чи дату народження користувача.',
      fdCleartextFix: 'Перейдіть на HTTPS і вимкніть звичайний HTTP у застосунку.',
      fdJwtUnsigned: 'Токен без підпису',
      fdJwtGuessable: 'Токен із ключем, який легко вгадати: {key}',
      fdJwtForgeWhy: 'Будь-хто може зробити такий токен для будь-якого користувача й увійти з ним.',
      fdJwtForgeFix: 'Підписуйте токени довгим випадковим ключем і не приймайте токени без підпису.',
      fdJwtLong: { one: 'Токен діє {n} день', few: 'Токен діє {n} дні', many: 'Токен діє {n} днів', other: 'Токен діє {n} дня' },
      fdJwtForever: 'Токен діє безстроково',
      fdJwtLongWhy: 'Вкрадений токен працюватиме весь цей час.',
      fdJwtLongFix: 'Видавайте токени на хвилини чи години й оновлюйте їх через refresh token.',
      fdPasswordAnswer: 'Пароль у відповіді',
      fdPasswordAnswerWhy: 'Сервер не має повертати пароль, навіть як хеш: хеш можна підібрати.',
      fdPasswordAnswerFix: 'Приберіть це поле з відповіді.',
      fdClientTrusted: 'Застосунок сам задає «{field}»',
      fdClientTrustedWhy: 'Якщо сервер цьому вірить, будь-хто підставить своє значення. Змініть його в запиті й подивіться, що зробить сервер.',
      fdClientTrustedFix: 'Рахуйте значення на сервері й не зважайте на те, що прийшло.',
      fdObjectId: 'Доступ за номером: {name}',
      fdObjectIdWhy: 'Якщо сервер не перевіряє власника, інший номер відкриє чужі дані. Перевірте на двох власних акаунтах.',
      fdObjectIdFix: 'Перевіряйте на сервері, що запис належить користувачу.',
      fdSharedLogin: 'Один логін на всіх: {login}',
      fdSharedLoginWhy: 'Застосунок входить від свого імені. Будь-хто може дістати цей пароль із застосунку й працювати із сервером замість нього.',
      fdSharedLoginFix: 'Приберіть пароль із застосунку, змініть його на сервері й давайте доступ кожному користувачу окремо.',
      fdUrlPhone: 'Номер телефону в адресі запиту',
      fdUrlEmail: 'Пошта в адресі запиту',
      fdUrlPersonWhy: 'Адреси запитів лишаються в логах серверів і проксі, а номер чи пошту легко підмінити. Перевірте на двох власних акаунтах, що відповість сервер.',
      fdUrlPersonFix: 'Передавайте це в тілі запиту, а на сервері перевіряйте, хто питає.',
      fdLookupPhone: 'Пошук людини за номером телефону',
      fdLookupEmail: 'Пошук людини за поштою',
      fdLookupWhy: 'Якщо сервер відповідає на будь-який номер чи адресу, чужі дані можна зібрати перебором. Перевірте на двох власних акаунтах.',
      fdLookupFix: 'Віддавайте лише дані користувача, який увійшов.',
      fdServerError: 'Помилка видає внутрішні деталі: {what}',
      fdServerErrorWhy: 'Видно, як побудовано код і базу даних, а це полегшує атаку.',
      fdServerErrorFix: 'Відповідайте загальним повідомленням, а деталі лишайте в журналі сервера.',
      fdDatabase: 'Адреса бази даних разом із паролем',
      fdDatabaseWhy: 'Хто її побачить, зможе увійти в базу й прочитати чи змінити все, якщо база відкрита з інтернету.',
      fdDatabaseFix: 'Змініть пароль, тримайте адресу лише на сервері й закрийте базу від зовнішніх підключень.',
      fdServerFile: 'Сервер віддає власний файл: {what}',
      fdServerFileWhy: 'Файли сервера не призначені для користувачів. Один такий файл часто означає, що можна прочитати й інші, зокрема з паролями.',
      fdServerFileFix: 'Не складайте шлях до файлу з того, що надіслав застосунок, і перевірте, що код виконується, а не віддається як текст.',
      fdJavaObject: 'Застосунок надсилає об\'єкт Java',
      fdJavaObjectWhy: 'Якщо сервер розпаковує його без перевірки, змінений об\'єкт може змусити його виконати чужий код.',
      fdJavaObjectFix: 'Надсилайте прості дані, наприклад JSON. Якщо об\'єкти Java потрібні, дозвольте лише відомі класи.',
      fdInternal: 'Внутрішня адреса у відповіді',
      fdInternalWhy: 'Видно, як побудовано мережу за сервером.',
      fdInternalFix: 'Віддавайте лише публічні адреси.',
      fdVersion: 'Сервер називає свою версію: {version}',
      fdVersionWhy: 'Відомі вразливості цієї версії легко знайти.',
      fdVersionFix: 'Сховайте версію в налаштуваннях сервера.',
      fdCard: 'Повний номер картки у відповіді',
      fdCardWhy: 'Хто отримає відповідь, отримає й номер картки.',
      fdCardFix: 'Надсилайте лише останні чотири цифри.',
      fdTrackerEmail: 'Email іде в аналітику',
      fdTrackerPhone: 'Номер телефону йде в аналітику',
      fdTrackerLocation: 'Геолокація йде в аналітику',
      fdTrackerIban: 'Номер банківського рахунку йде в аналітику',
      fdTrackerWhy: 'Інша компанія отримує особисті дані користувача, часто без його відома.',
      fdTrackerFix: 'Не надсилайте їх або замініть випадковим ідентифікатором.',
      secRulesTitle: 'Правила безпеки',
      secRulesNone: 'Правил ще немає',
      rulesBuiltin: 'Вбудовані правила',
      rulesBuiltinNote: 'За цими правилами працює аналізатор. Змінити їх не можна, але будь-яке можна вимкнути або зробити на його основі своє.',
      ruleNotReported: 'Низький рівень: вимкнено, доки ви не ввімкнете.',
      rulesSearchHint: 'Назва, id, шаблон або поле',
      ruleDeleted: 'Правило видалено',
      copyIt: 'Копіювати',
      ruleMakeOwn: 'Зробити своє на його основі',
      rulesNoneText: 'Додайте правило або імпортуйте чужий набір, щоб перевіряти трафік за власними шаблонами.',
      ruleAdd: 'Додати правило',
      ruleTitleLabel: 'Назва знахідки',
      ruleLevel: 'Рівень',
      rulePatternKind: 'Збіг',
      ruleContains: 'Містить',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Ігнорувати регістр',
      ruleWhere: 'Де шукати',
      ruleWhereHint: 'Залиште порожнім, щоб шукати скрізь.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'Заголовки запиту',
      ruleWhereReqBody: 'Тіло запиту',
      ruleWhereRespHeader: 'Заголовки відповіді',
      ruleWhereRespBody: 'Тіло відповіді',
      ruleHost: 'Хост (необов\'язково)',
      ruleMethod: 'Метод (необов\'язково)',
      ruleWhyLabel: 'Чому це важливо (необов\'язково)',
      ruleFixLabel: 'Як виправити (необов\'язково)',
      ruleDelete: 'Видалити',
      ruleNeedsPattern: 'Правилу потрібні назва й шаблон',
      rulesMine: 'Мої правила',
      rulesOnN: 'Увімкнені ({n})',
      rulesOffN: 'Вимкнені ({n})',
      rulesCount: 'увімкнено {on} з {n}',
      rulesShown: '{n} з {all}',
      rulesMoreN: 'Показати ще ({n})',
      rulesSort: 'Сортування',
      rulesSortId: 'За номером',
      rulesSortName: 'За назвою',
      rulesSortLevel: 'Спершу високий рівень',
      ruleBasedOn: 'На основі {id}',
      ruleBasedOnText: 'Перевірка та сама, що й у вбудованому правилі, разом з умовами. Назва, рівень, хост, метод і списки нижче ваші.',
      ruleWordsHint: 'Через кому. Порожньо: як у вбудованому правилі.',
      ruleNeedsTitle: 'Правилу потрібна назва',
      ruleBuiltinOn: '{id} теж увімкнене й знайде те саме',
      ruleTurnOff: 'Вимкнути',
      rulesImport: 'Імпорт',
      rulesExport: 'Експорт',
      rulesBadFile: 'Це не список правил',
      rulesNoNew: 'Нових правил немає',
      rulesImported: { one: 'Додано {n} правило', few: 'Додано {n} правила', many: 'Додано {n} правил', other: 'Додано {n} правила' },
      allHostsN: 'Усі ({n})',
      noMatches: 'Збігів немає',
      regexGroupUnclosed: 'Дужка ( не закрита',
      regexGroupUnopened: 'Зайва дужка )',
      regexClassUnclosed: 'Дужка [ не закрита',
      regexNothingToRepeat: 'Перед знаком повтору нічого немає',
      regexLookAround: '(?=…), (?!…) і (?<=…) не підтримуються',
      regexBackReference: 'Посилання на групи, як-от \\1, не підтримуються',
      regexEscape: 'Невідома послідовність після \\',
      regexTooBig: 'Шаблон завеликий',
      regexBad: 'Помилка в regex: {reason}',
      regexAt: '{what}, символ {n}',
    },
    es: {
      loginTitle: 'Modo escritorio',
      loginText: 'Introduzca el código de 6 dígitos de HttpSapsan en el teléfono (Ajustes → Modo escritorio).',
      codeLabel: 'Código',
      signIn: 'Iniciar sesión',
      codeLen: 'El código tiene 6 dígitos.',
      wrongCode: 'Código incorrecto. Intentos restantes: {n}.',
      wrongCodeNoN: 'Código incorrecto.',
      rotated: 'El código cambió tras demasiados intentos fallidos. Consulte el nuevo código en el teléfono.',
      sessionEnded: 'La sesión ha terminado. Introduzca el código del teléfono para volver a entrar.',
      tooMany: 'Demasiados intentos. Espere un minuto y vuelva a intentarlo.',
      loginFailed: 'Error al iniciar sesión (HTTP {n}).',
      noConn: 'Sin conexión con el teléfono',
      connecting: 'Conectando…',
      capturing: 'Capturando',
      stopped: 'Captura detenida',
      paused: 'Actualizaciones en pausa',
      liveTitle: 'En directo: la lista se actualiza a medida que llegan las solicitudes',
      logout: 'Cerrar sesión',
      exportBtn: 'Exportar',
      exportHar: 'Exportar HAR',
      harAll: 'Todas las solicitudes ({n})',
      harFiltered: 'Filtradas ({n})',
      harPreparing: 'Preparando HAR…',
      harFailed: 'Error al exportar HAR',
      postmanNode: 'Exportar a Postman…',
      postmanTitle: 'Exportar a Postman',
      postmanName: 'Nombre de la colección',
      postmanPerEp: 'Una solicitud por endpoint',
      postmanPerEpHint: 'Un endpoint es el mismo método y ruta; se conserva la última llamada, con su respuesta como ejemplo.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'Todas las solicitudes',
      postmanFilteredWhat: 'Solicitudes filtradas',
      postmanPreparing: 'Preparando la colección de Postman…',
      postmanFailed: 'Error al exportar a Postman',
      exportAction: 'Exportar',
      cancel: 'Cancelar',
      theme_phone: 'Tema: como en el teléfono',
      theme_auto: 'Tema: sistema',
      theme_light: 'Tema: claro',
      theme_dark: 'Tema: oscuro',
      theme_warm: 'Tema: oscuro cálido',
      theme_dracula: 'Tema: Dracula',
      appearance: 'Apariencia: tema e idioma',
      themeHead: 'Tema',
      themePhone: 'Como en el teléfono',
      themeAuto: 'Sistema',
      themeLight: 'Claro',
      themeDark: 'Oscuro',
      themeWarm: 'Oscuro cálido',
      themeDracula: 'Dracula',
      langHead: 'Idioma',
      langAuto: 'Idioma del navegador',
      searchPh: 'Filtrar: método, host, ruta, estado, app…',
      app: 'App',
      noApp: 'App desconocida',
      sentApp: 'Enviada desde HttpSapsan',
      treeTitle: 'Apps',
      treeSearch: 'Buscar una app, un host o un endpoint',
      treeCollapse: 'Contraer todo',
      treeExpandAll: 'Expandir todo',
      treeNothing: 'No se encontró nada',
      treeWaiting: 'Las apps aparecen aquí con su tráfico',
      treeFilter: 'Mostrar solo esto',
      treeUnfilter: 'Mostrar todo',
      treeExpand: 'Expandir',
      treeFold: 'Contraer',
      copyName: 'Copiar nombre',
      treeResize: 'Arrastre para cambiar el tamaño del árbol',
      moreActions: 'Más acciones',
      selectedN: 'Seleccionadas: {n}',
      selectedWhat: 'Solicitudes seleccionadas',
      clearBtn: 'Borrar todas las solicitudes',
      deleteShown: 'Eliminar mostradas ({n})',
      deleteShownQ: '¿Eliminar {n}?',
      clearTitle: '¿Borrar todas las solicitudes?',
      clearConfirm: 'También desaparecerán del teléfono. Las solicitudes fijadas se conservan.',
      clearAction: 'Borrar',
      cleared: 'Borrado',
      clearFailed: 'No se pudo borrar (HTTP {n}).',
      deleteTitle: '¿Eliminar solicitudes?',
      deleteConfirm: 'Se eliminarán aquí y en el teléfono: {n}.',
      deleteAction: 'Eliminar',
      deleteOne: 'Eliminar',
      deleteN: 'Eliminar ({n})',
      deleted: 'Eliminado',
      deletedN: 'Eliminadas: {n}',
      deleteFailed: 'No se pudo eliminar (HTTP {n}).',
      wrapTitle: 'Ajustar líneas largas',
      indentN: 'Sangría {n}',
      indentTitle: 'Sangría de JSON: 2 o 4 espacios',
      highlightAll: 'Resaltar todo',
      graphqlQuery: 'Consulta GraphQL',
      onlyDecrypted: 'Solo descifradas',
      errors: 'Errores',
      reset: 'Restablecer',
      resetFilters: 'Restablecer filtros',
      shownOf: '{a} de {b}',
      colApp: 'App',
      colMethod: 'Método',
      colStatus: 'Estado',
      colSize: 'Tamaño',
      pinned: 'Fijadas',
      allRequests: 'Todas las solicitudes',
      waiting: 'Esperando tráfico…',
      waitingHint: 'Inicie la captura en HttpSapsan en el teléfono: las solicitudes aparecerán aquí a medida que lleguen.',
      noMatch: 'Nada coincide con el filtro',
      noMatchHint: 'Solicitudes ocultas por el filtro: {n}.',
      newAbove: '↑ nuevas: {n}',
      notDecrypted: 'Sin descifrar',
      metaOnly: 'Solo metadatos',
      certRejectedPinned: 'La app rechazó el certificado de HttpSapsan{r} aunque está en el almacén del sistema: lo más probable es que fije certificados. Ahora el host pasa sin descifrar, solo con metadatos.',
      handshakeDropped: 'La app cerró la conexión durante el handshake TLS{r} sin rechazar el certificado. Los navegadores suelen cancelar así las solicitudes; si la app lo sigue haciendo con este host, el host pasará sin descifrar.',
      certRejected: 'La app no confía en el certificado de HttpSapsan del almacén del usuario{r}. Desde Android 7 la mayoría de las apps solo confían en certificados del sistema, salvo que permitan los de usuario; algunas además fijan certificados. Ahora el host pasa sin descifrar, solo con metadatos.',
      certRejectedMissing: 'La app rechazó el certificado de HttpSapsan{r}: no está instalado en el teléfono, así que ninguna app confía en él. Instálelo desde HttpSapsan en el teléfono. Ahora el host pasa sin descifrar, solo con metadatos.',
      errUnreachable: 'No se puede conectar con el servidor:{r}',
      errUpstream: 'Servidor de origen:{r}',
      errTimeout: 'Tiempo de conexión agotado',
      icClientGone: "La app dejó de esperar mientras la solicitud estaba retenida; no se envió",
      icRepeatAborted: "Cancelada por HttpSapsan: la misma solicitud se canceló hace un momento",
      icStoppedBefore: "La captura se detuvo antes de retener la solicitud; no se envió",
      icAborted: "Cancelada por la retención de HttpSapsan: la solicitud no se envió",
      icStoppedHeld: "La captura se detuvo mientras la solicitud estaba retenida; no se envió",
      unitB: 'B',
      unitKB: 'KB',
      unitMB: 'MB',
      unitMs: 'ms',
      unitS: 's',
      tcpConn: 'Conexión TCP',
      errShort: 'ERR',
      selectHint: 'Seleccione una solicitud para ver sus detalles',
      keysSelect: 'elegir',
      keysOpen: 'abrir',
      keysSearch: 'buscar',
      tabRequest: 'Solicitud',
      tabResponse: 'Respuesta',
      tabFrames: 'Tramas',
      copyUrl: 'Copiar URL',
      copyCurl: 'Copiar como cURL',
      exportOne: 'Exportar HAR',
      close: 'Cerrar',
      gone: 'Esta solicitud ya no existe en el teléfono.',
      unavailable: 'No disponible: HttpSapsan en el teléfono aún no lo admite. Actualícelo.',
      loadFailed: 'No se pudo cargar: {e}',
      loading: 'Cargando…',
      connection: 'Conexión',
      noTls: 'sin TLS',
      clientAddr: 'Cliente {a}',
      serverAddr: 'Servidor {a}',
      kTiming: 'Tiempos',
      timeSend: 'Envío',
      timeWait: 'Espera',
      timeReceive: 'Recepción',
      connReused: 'La conexión ya estaba abierta',
      started: 'Inicio',
      duration: 'Duración',
      sentBytes: 'Enviado: {n} B',
      receivedBytes: 'Recibido: {n} B',
      error: 'Error',
      pinnedYes: 'Fijada',
      st_active: 'En curso',
      st_done: 'Completada',
      st_error: 'Error',
      c1xx: 'Informativo',
      c2xx: 'Correcto',
      c3xx: 'Redirección',
      c4xx: 'Error del cliente',
      c5xx: 'Error del servidor',
      requestLine: 'Línea de solicitud',
      query: 'Parámetros de consulta',
      headers: 'Encabezados',
      cookies: 'Cookies',
      body: 'Cuerpo',
      noHeaders: 'Sin encabezados',
      noResponse: 'Aún no hay respuesta',
      ndTunnel: 'Esta conexión TLS pasó sin descifrar, así que sus encabezados y su cuerpo no son visibles, solo los metadatos. Normalmente la app no confía en un certificado de usuario; también puede fijar certificados, o el host está en la lista de exclusión.',
      ndTunnelPinned: 'Esta conexión TLS pasó sin descifrar, así que sus encabezados y su cuerpo no son visibles, solo los metadatos. El certificado está en el almacén del sistema, así que lo más probable es que la app fije certificados, o el host está en la lista de exclusión.',
      ndTunnelMissing: 'Esta conexión TLS pasó sin descifrar, así que sus encabezados y su cuerpo no son visibles, solo los metadatos. El certificado de HttpSapsan no está instalado en el teléfono, así que las apps no confían en él; el host también puede estar en la lista de exclusión.',
      ndTls: 'La conexión se descifró, pero no transporta HTTP, así que no hay encabezados que mostrar.',
      ndTcp: 'Es una conexión TCP simple, no HTTP: solo se registra su tamaño.',
      m_format: 'Formato',
      m_tree: 'Árbol',
      m_text: 'Texto',
      m_hex: 'Hex',
      m_image: 'Imagen',
      m_proto: 'Protobuf',
      pbGuessed: 'El Content-Type no indica protobuf: el cuerpo se lee como protobuf porque se puede analizar como tal.',
      pbNoSchema: 'Sin esquema: solo números de campo y tipos wire.',
      pbMessage: 'Mensaje {n}',
      pbFields: 'campos: {n}',
      pbTrailers: 'Trailers',
      pbCompressed: 'comprimido, no se pudo descomprimir',
      pbFlag: 'protobuf',
      growing: 'aún llegando',
      growingTitle: 'La respuesta aún está llegando: {n} hasta ahora. Actualice para ver el resto.',
      refreshBody: 'Actualizar',
      decoded: 'decodificado',
      truncated: 'truncado',
      decodedTitle: 'Descomprimido según el Content-Encoding',
      truncatedTitle: 'El teléfono guardó solo el principio de este cuerpo',
      emptyBody: 'Cuerpo vacío',
      searchBody: 'Buscar en el cuerpo',
      prevMatch: 'Coincidencia anterior (Mayús+Intro)',
      nextMatch: 'Coincidencia siguiente (Intro)',
      hitsMore: '{n} más sin mostrar',
      copyBody: 'Copiar cuerpo',
      m_parts: 'Partes',
      saveBody: 'Guardar el cuerpo como archivo',
      savePart: 'Guardar esta parte',
      saveTrunc: 'Solo se guardó el principio: el teléfono conservó parte de este cuerpo',
      noParts: 'No se encontraron las partes de este cuerpo multipart',
      moreBytes: '… {n} bytes más',
      moreItems: '… {n} más',
      bigPlain: 'El cuerpo es grande, así que se muestra sin resaltado.',
      imageFailed: 'No se puede mostrar la imagen',
      items: 'elementos: {n}',
      keys: 'claves: {n}',
      frames: 'Tramas: {n}',
      lastFrames: 'se muestran las últimas {n}',
      noFrames: 'Aún no hay tramas',
      copied: 'Copiado',
      curlBodyFile: 'cURL copiado. Guarde el cuerpo binario por separado como body.bin',
      copyFailed: 'No se pudo copiar',
      curlNone: 'No hay cURL para esta solicitud',
      newRequest: 'Nueva solicitud',
      paneDetails: 'Detalles',
      noDrafts: 'No hay borradores',
      replay: 'Repetir',
      replayTitle: 'Enviar de nuevo esta solicitud, sin cambios',
      clone: 'Clonar',
      copyPrefix: 'Copia',
      closeDraft: 'Cerrar borrador',
      tooManyDrafts: 'Elimine primero los borradores que no necesite en «Borradores» (50 como máximo).',
      methodLabel: 'Método',
      customMethod: 'Otro…',
      methodPh: 'MÉTODO',
      send: 'Enviar',
      sending: 'Enviando…',
      sentAs: 'Enviada, solicitud n.º {n}',
      openSent: 'Abrir',
      http1Only: 'Solo HTTP/1.1',
      http1Title: 'No ofrecer HTTP/2 al servidor',
      addParam: 'Añadir parámetro',
      addHeader: 'Añadir encabezado',
      addField: 'Añadir campo',
      hName: 'Nombre',
      hValue: 'Valor',
      hKey: 'Clave',
      hOn: 'Enviar este encabezado',
      remove: 'Quitar',
      b_none: 'Ninguno',
      b_text: 'Texto',
      b_json: 'JSON',
      b_form: 'Formulario',
      noBody: 'La solicitud no tiene cuerpo',
      formatJson: 'Formatear',
      jsonError: 'JSON no válido: {e}',
      jsonJump: ' (haga clic para ir allí)',
      noCt: 'Sin encabezado Content-Type.',
      addCt: 'Añadir {v}',
      binBody: 'Cuerpo binario, {n} bytes (no editable)',
      binSent: 'Se envía tal cual.',
      dropBody: 'Quitar cuerpo',
      b_mp: 'Formulario (multipart)',
      pickFile: 'Elegir archivo',
      pickFileTitle: 'Enviar un archivo como cuerpo; también puede soltarlo aquí',
      fileTooBig: 'El archivo es demasiado grande: el límite es {n}.',
      fileReadErr: 'No se pudo leer el archivo.',
      fileBody: 'Archivo {f}, {n} bytes',
      asText: 'Editar como texto',
      addTextField: 'Añadir campo de texto',
      addFileField: 'Añadir campo de archivo',
      replaceFile: 'Reemplazar',
      noFileName: 'sin nombre de archivo',
      mpAuto: 'La cabecera Content-Type con el boundary se pone automáticamente.',
      mpEmpty: 'No hay campos. Añada un campo de texto o de archivo, o suelte archivos aquí.',
      lostBody: 'El cuerpo ({n} bytes) era demasiado grande para conservarlo al recargar la página.',
      bodyTrunc: 'El teléfono guardó solo el principio del cuerpo capturado: se envía recortado.',
      crlf: 'CRLF',
      crlfTitle: 'Enviar los saltos de línea como \\r\\n (multipart lo necesita)',
      hostDiff: 'El encabezado Host ({h}) no coincide con el host de la URL ({u}).',
      clAuto: 'El teléfono calcula Content-Length a partir del cuerpo.',
      hasCtrl: 'Contiene caracteres invisibles o que cambian la dirección del texto:',
      badMethod: 'El método solo puede contener letras latinas.',
      badUrl: 'La URL debe empezar por http:// o https:// e indicar un host.',
      badUrlSpace: 'La URL contiene un espacio o un carácter de control. Codifíquelo: un espacio es %20.',
      badHost: 'La dirección no es válida: compruebe el host y el puerto.',
      varsNeedColl: 'Las variables entre llaves dobles solo funcionan en las solicitudes de una colección.',
      hostH2: 'Con HTTP/2 el teléfono toma el host de la URL (:authority), así que este encabezado Host no se envía. Marque «Solo HTTP/1.1» para enviarlo.',
      sendFailed: 'No se pudo enviar: {e}',
      sendBad: 'El teléfono rechazó la solicitud: compruebe el método y la URL.',
      sendTooBig: 'La solicitud es demasiado grande (más de 48 MB).',
      sendForbidden: 'Rechazada (HTTP 403): abra esta página en la dirección que muestra HttpSapsan.',
      sendHttp: 'No se pudo enviar (HTTP {n}).',
      replaying: 'Enviando…',
      sentChip: 'Enviadas',
      typeAll: 'Todo',
      ft_text: 'Texto',
      ft_image: 'Imagen',
      ft_media: 'Multimedia',
      ft_binary: 'Binario',
      colType: 'Tipo',
      kServer: 'Servidor',
      tlsYes: 'sí',
      // Intercept (held requests).
      icInd: { one: 'Intercepción: {n} retenida', other: 'Intercepción: {n} retenidas' },
      auto_forward: 'dejarla pasar sin cambios',
      auto_synthetic: 'rechazarla con 502',
      auto_abort: 'cerrar la conexión',
      heldHead: 'Retenidas',
      heldHint: 'Pulse una petición para cambiarla antes de que salga',
      notifyBtn: 'Notificaciones',
      notifyTitle: 'Mostrar una notificación del sistema cuando se retiene una petición y esta pestaña está en segundo plano',
      notifyGranted: 'Notificaciones activadas.',
      notifyDenied: 'Las notificaciones de esta página están bloqueadas en los ajustes del navegador.',
      rulesBtn: 'Reglas',
      rulesTitle: 'Reglas de intercepción (solo lectura: se cambian en el teléfono)',
      forwardAll: 'Dejar pasar todas',
      forwardAllTitle: 'Enviar sin cambios todas las peticiones retenidas',
      heldForward: 'Dejar pasar',
      heldDrop: 'Rechazar',
      heldForwardTitle: 'Enviarla sin cambios',
      heldDropTitle: 'Responder a la app con 502 Bad Gateway; el servidor no recibe nada',
      heldOpenTitle: 'Abrir en el editor para cambiarla',
      secLeft: '{s} s',
      autoIn_forward: 'pasa en {s} s',
      autoIn_synthetic: 'se rechaza en {s} s',
      autoIn_abort: 'se cierra en {s} s',
      o_forwarded: 'dejada pasar',
      o_modified: 'enviada con cambios',
      o_synthetic: 'rechazada (respuesta {n})',
      o_aborted: 'conexión cerrada',
      o_autoForwarded: 'dejada pasar por el temporizador',
      o_autoSynthetic: 'rechazada por el temporizador (respuesta {n})',
      o_autoAborted: 'cerrada por el temporizador',
      o_clientGone: 'la app dejó de esperar',
      o_released: 'liberada sin cambios',
      o_notHeld: 'no retenida',
      o_repeatDropped: 'rechazada por repetición',
      decidedPhone: 'Ya se decidió en el teléfono: {o}.',
      decidedWeb: 'Ya se decidió en otra pestaña: {o}.',
      decidedSystem: 'Ya se decidió: {o}.',
      decidedReleased: 'Liberada sin cambios: se desactivó la intercepción o se borró la petición en el teléfono.',
      heldSentUnchanged: 'Dejada pasar sin cambios: sus ediciones no se enviaron. Siguen aquí para enviarlas como copia.',
      clientGone: 'La app ya no espera la respuesta, así que la petición no se envió.',
      heldNoLonger: 'La petición ya no está retenida.',
      notHeldBecause: 'no retenida: {r}',
      nh_no_observer: 'nadie estaba mirando',
      nh_queue_full: 'demasiadas peticiones retenidas a la vez',
      nh_app_host_full: 'demasiadas retenidas para esta app y este host',
      nh_bytes_full: 'los cuerpos retenidos ocuparon toda la memoria reservada',
      nh_body_too_large: 'el cuerpo supera el límite',
      nh_body_unbounded: 'el cuerpo no tiene un final conocido',
      nh_body_slow: 'el cuerpo llegó demasiado despacio',
      nh_excluded: 'este tipo no se intercepta (gRPC, SSE, CONNECT)',
      by_phone: 'en el teléfono',
      by_web: 'desde la web',
      by_timer: 'por el temporizador',
      by_system: 'por HttpSapsan',
      heldFor: 'retenida {d}',
      notifHeld: 'Petición retenida',
      rulesHead: 'Reglas de intercepción',
      rulesNone: 'Aún no hay reglas: no se retiene nada.',
      ruleUnknownApp: 'app desconocida',
      ruleHold: 'Retener',
      ruleSkip: 'Omitir',
      ruleAnyMethod: 'cualquier método',
      ruleAnyHost: 'cualquier host',
      ruleAnyApp: 'cualquier app',
      ruleHttpsOnly: 'solo HTTPS',
      ruleOff: 'desactivada',
      icTimer: 'Temporizador {s} s, luego: {a}',
      icQuic: 'QUIC está bloqueado mientras la intercepción está activada, así que las apps vuelven a TCP.',
      icNoQuic: 'QUIC no está bloqueado: las peticiones por HTTP/3 pasan sin retención.',
      icReadOnly: 'Las reglas se cambian en el teléfono.',
      icSwitch: 'Intercepción',
      releasedN: 'Dejadas pasar: {n}',
      heldDone: 'Hecho',
      heldInvalid: 'El teléfono no aceptó el cambio: {e}',
      heldTab: 'Retenida',
      heldHostFixed: 'Solo se pueden cambiar la ruta y la query: el esquema, el host y el puerto se quedan como estaban.',
      modForward: 'Editar y dejar pasar',
      modForwardTitle: 'Enviarla con los cambios hechos aquí',
      drop502: 'Rechazar (502)',
      dropAbort: 'Cerrar la conexión',
      extend15: '+15 s',
      extendTitle: 'Retener 15 s más. Las apps con OkHttp suelen rendirse tras unos 7 s de espera, diga lo que diga el temporizador.',
      sendCopy: 'Enviar una copia',
      sendCopyTitle: 'Envía lo que hay ahora en el editor como una petición nueva desde el teléfono',
      stHeld: 'pausa',
      openHeld: 'Abrir en el editor',
      kIntercept: 'Intercepción',
      origRequest: 'Petición original (antes del cambio)',
      // Mocks and rewrites.
      mkBtn: 'Mocks',
      mkBtnTitle: 'Mocks y reescrituras: responder en lugar del servidor, cambiar solicitudes y respuestas',
      mkTitle: 'Mocks y reescrituras',
      mkInd: { one: 'Mocks: {n} regla', other: 'Mocks: {n} reglas' },
      mkIndTitle: 'Las reglas de mocks están activas y cambian el tráfico en vivo. Haga clic para verlas.',
      mkChip: 'Mocks',
      mkEnabled: 'Mocks activados',
      mkEnabledTitle: 'El interruptor de todas las reglas. A diferencia de la intercepción, los mocks siguen activos cuando la captura vuelve a empezar.',
      mkStateOn: 'activos',
      mkStateIdle: 'ninguna regla activa',
      mkStateOff: 'desactivados',
      mkNew: 'Nueva regla',
      mkNewRule: 'Nueva regla',
      mkUnsaved: 'sin guardar',
      mkImport: 'Importar',
      mkImportAdd: 'Importar y añadir a las reglas',
      mkImportReplace: 'Importar en lugar de todas las reglas',
      mkExport: 'Exportar a JSON',
      mkEmpty: 'Aún no hay reglas. Cree una, o abra una solicitud y elija «Crear un mock con esta respuesta» en su menú.',
      mkNoSel: 'Elija una regla a la izquierda',
      mkOrderHint: 'El orden importa: para cada tipo de cambio se usa la primera regla activa que coincide.',
      mkNotHere: 'Las reglas nunca tocan el tráfico del propio HttpSapsan, los hosts excluidos (sin descifrar), los handshakes de WebSocket ni CONNECT. Mientras los mocks están activos, QUIC se bloquea y las apps usan TCP.',
      mkRuleOn: 'Regla activa',
      mkUp: 'Subir',
      mkDown: 'Bajar',
      mkHitsTitle: 'Coincidencias: {n}. Última vez: {t}.',
      mkHitsNever: 'Aún no ha coincidido.',
      mkShadowed: 'Sin efecto: «{r}» se aplica antes a las mismas solicitudes',
      mkShadowedMock: 'Sin efecto: el mock «{r}» responde a estas solicitudes',
      mkBypass: 'En algunas apps o en todas, estos hosts pasan sin descifrar (exclusión), así que la regla no se aplica ahí: {h}',
      mkName: 'Nombre',
      mkNamePh: 'Opcional: se muestra en la lista',
      mkAction: 'Qué hace',
      act_mock: 'Simular la respuesta',
      act_rewriteResponse: 'Reescribir la respuesta',
      act_rewriteRequest: 'Reescribir la solicitud',
      actShort_mock: 'Mock',
      actShort_rewriteResponse: 'Respuesta',
      actShort_rewriteRequest: 'Solicitud',
      actHint_mock: 'HttpSapsan responde por sí mismo: no se llama al servidor. Una regla de intercepción aún retiene la solicitud primero.',
      actHint_rewriteResponse: 'La solicitud va al servidor; su respuesta se cambia a la vuelta.',
      actHint_rewriteRequest: 'La solicitud se cambia antes de ir al servidor. La intercepción y las demás reglas ven la solicitud cambiada.',
      mkMatch: 'Qué solicitudes',
      mkHosts: 'Hosts',
      mkHostsPh: 'api.example.com, *.example.com (vacío: cualquier host)',
      mkMethods: 'Métodos',
      mkMethodsPh: 'GET, POST (vacío: cualquiera)',
      mkPath: 'Ruta',
      mkPathPrefix: 'empieza por',
      mkPathGlob: 'máscara con *',
      mkPathPh: '/v1/users (vacío: cualquier ruta)',
      mkQuery: 'Parámetro de query',
      mkQueryName: 'Nombre',
      mkQueryValue: 'Valor (vacío: cualquiera, se admite *)',
      mkApps: 'Apps',
      mkAppsPh: 'nombres de paquete (vacío: cualquier app; ? para tráfico sin app)',
      mkAppsSeen: 'Añadir una app de la captura',
      mkAppsNone: 'Aún no hay apps en la captura.',
      mkResponse: 'Respuesta',
      mkRequest: 'Solicitud',
      mkStatus: 'Estado',
      mkStatusKeep: 'sin cambios',
      mkStatusMockHint: 'De 200 a 599; vacío significa 200.',
      mkStatusHint: 'De 200 a 599; vacío conserva el estado del servidor.',
      mkHeadersHint: 'HttpSapsan pone Content-Length. Content-Type se detecta por el texto o el archivo si no se indica aquí.',
      mkHeaderOps: 'Cambios de encabezados',
      mkOp: 'Cambio',
      op_set: 'Fijar',
      op_add: 'Añadir',
      op_remove: 'Quitar',
      mkAddChange: 'Añadir un cambio',
      mkHeaderOpsHint: 'Fijar reemplaza todos los encabezados con ese nombre, Añadir agrega uno más, Quitar los elimina. HttpSapsan pone Content-Length, Transfer-Encoding y los encabezados hop-by-hop.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding y los encabezados hop-by-hop no se pueden cambiar.',
      mkMethod: 'Método',
      mkMethodKeep: 'sin cambios',
      mkNewPath: 'Nueva ruta',
      mkNewPathPh: '/v2/users (sin query; vacío: sin cambios)',
      mkQueryOps: 'Cambios de parámetros de query',
      mkAddParam: 'Añadir un parámetro',
      bk_keep: 'Sin cambios',
      bk_empty: 'Vacío',
      bk_inline: 'Texto',
      bk_file: 'Archivo',
      bk_findReplace: 'Buscar y reemplazar',
      mkBodyEmpty: 'La respuesta no tiene cuerpo.',
      mkBodyKeep: 'El cuerpo va tal cual.',
      mkInlineSize: '{s} de {n}',
      mkInlineOver: 'Más de {n}: guárdelo como archivo.',
      mkToFile: 'Guardar como archivo',
      mkInlineHint: 'Se envía como texto UTF-8. Para datos binarios o cuerpos de más de 1 MB use un archivo.',
      mkWholeHint: 'Reemplaza todo el cuerpo. Una respuesta comprimida se envía sin comprimir.',
      mkBinary: 'Cuerpo binario, {n}',
      mkReplaceText: 'Todas las reglas del teléfono se reemplazan por las del archivo, y se borran los archivos de cuerpo de las reglas quitadas.',
      mkBinToText: 'Reemplazar por texto',
      mkPick: 'Elegir un archivo',
      mkPickOther: 'Elegir otro archivo',
      mkDrop: 'o suéltelo aquí (hasta {n})',
      mkUploading: 'Subiendo: {p} %',
      mkUploadFail: 'No se pudo subir el archivo: {e}',
      mkFileTooBig: 'El archivo supera {n}.',
      mkNoSpace: 'Los archivos de cuerpo ya ocupan {n} en el teléfono: borra antes algunas reglas.',
      mkFileHint: 'Se envía desde el almacenamiento del teléfono a medida que se lee, nunca entero en memoria. Content-Type y Content-Length se toman del archivo si no se indican arriba.',
      mkUseFileType: 'Usar el tipo del archivo: {type}',
      mkFileReqHint: 'Se envía desde el almacenamiento del teléfono en lugar del cuerpo de la solicitud.',
      mkFind: 'Buscar',
      mkReplace: 'Reemplazar por',
      mkRegex: 'Expresión regular',
      mkIgnoreCase: 'Ignorar mayúsculas',
      mkAddPair: 'Añadir un par',
      mkFrHint: 'Los cuerpos comprimidos se descomprimen y se envían sin comprimir. Los cuerpos de más de {n} y los flujos (gRPC, SSE) pasan sin cambios. En una expresión regular, $1 inserta el primer grupo.',
      mkDelay: 'Retraso',
      mkDelayL: 'Retraso antes de la respuesta, segundos',
      mkDelayHint: 'De 0 a {n} s. Funciona con cualquier tipo de regla.',
      mkSave: 'Guardar',
      mkSaved: 'Guardado en el teléfono.',
      mkRuleGone: 'Esta regla se eliminó en el teléfono. Al guardar se creará de nuevo.',
      mkRevert: 'Deshacer cambios',
      mkDelete: 'Borrar regla',
      mkDelTitle: '¿Borrar la regla?',
      mkDelText: 'La regla «{n}» se quitará del teléfono.',
      mkDelFile: 'Su archivo de cuerpo {f} también se borra y no se puede recuperar.',
      mkDiscardTitle: '¿Descartar los cambios?',
      mkDiscardText: 'La regla del editor tiene cambios sin guardar.',
      mkDiscard: 'Descartar',
      mkReplaceTitle: '¿Reemplazar todas las reglas?',
      mkReplaceOk: 'Reemplazar',
      mkImported: 'Reglas importadas: {n}.',
      mkMissing: 'Desactivadas hasta que se vuelva a elegir su archivo de cuerpo: {ids}.',
      mkImportBad: 'No se pudo importar: {e}',
      mkErrRule: 'Regla #{n}: {e}',
      mkFromFlow: 'Crear un mock con esta respuesta',
      mkFromReq: 'Crear mock',
      mkFromFlowNo: 'No se puede crear el mock: {e}',
      tagMock: 'Mock',
      tagRewritten: 'Reescrita',
      tagMockTitle: 'Respondida por la regla de mock #{n}: no se llamó al servidor',
      tagReqTitle: 'Solicitud reescrita por la regla #{n}',
      tagRespTitle: 'Respuesta reescrita por la regla #{n}',
      kMock: 'Mocks',
      tr_request: 'solicitud reescrita (#{n})',
      tr_mock: 'respondida por un mock (#{n})',
      tr_response: 'respuesta reescrita (#{n})',
      tr_body: 'cuerpo cambiado',
      tr_delay: 'retraso de {d}',
      tr_skipped: 'regla #{n} omitida: {r}',
      sk_body_too_large: 'el cuerpo supera el límite para cambios',
      sk_body_slow: 'el cuerpo llegó demasiado despacio',
      sk_streaming: 'es un flujo (gRPC, SSE)',
      sk_undecodable: 'no se pudo descomprimir el cuerpo',
      sk_file_missing: 'falta el archivo de cuerpo',
      sk_bad_url: 'no se pudo formar la nueva URL',
      sk_client_body: 'no se pudo leer el cuerpo de la app',
      origReqMock: 'Solicitud antes de que la cambiara la regla #{n}',
      origRespMock: 'Respuesta antes de que la cambiara la regla #{n}',
      mkSameBody: 'sin cambios',
      mkBodyNotKept: 'cambiado (no se guarda el original)',
      me_name: 'el nombre supera los 200 caracteres',
      me_delay: 'el retraso debe estar entre 0 y 60 s',
      me_status: 'el estado debe ser un número de 200 a 599',
      me_notHeader: '{h} no es un encabezado',
      me_headerName: 'nombre de encabezado no válido {h}',
      me_locked: '{h} no se puede cambiar: lo pone HttpSapsan',
      me_headerValue: 'el valor del encabezado {h} tiene un salto de línea o un carácter no permitido',
      me_method: 'método no válido {m}',
      me_newPath: 'la nueva ruta debe empezar por / y no tener query, espacios, comillas, llaves, < > [ ] | \\ ^ ` ni caracteres de control (codifíquelos con %)',
      me_hostInvalid: 'no es un host: {h}. Escriba un nombre como api.example.com, sin https:// ni ruta; el puerto, tras dos puntos',
      me_pathStar: '«Empieza por» compara el texto tal cual, * incluido. Para una máscara elija «Máscara con *»',
      me_replaceLong: 'un texto de búsqueda o de reemplazo supera los 64 KB',
      me_inlineTotal: 'los cuerpos de texto de todas las reglas ocupan juntos más de {n} MB: guarde los grandes como archivos',
      me_queryParam: 'un parámetro de query tiene caracteres de control o es demasiado largo',
      me_inline: 'un cuerpo de texto ocupa como máximo 1 MB: use un archivo',
      me_noFile: 'no se eligió archivo de cuerpo',
      me_fileMissing: 'falta el archivo de cuerpo: elíjalo de nuevo',
      me_fileBig: 'el archivo de cuerpo supera 100 MB',
      me_frMock: 'un mock responde con un cuerpo entero: buscar y reemplazar es para reescrituras',
      me_frPairs: 'buscar y reemplazar necesita de 1 a {n} pares',
      me_frEmpty: 'un campo «Buscar» está vacío',
      me_regex: 'expresión regular no válida: {e}',
      me_maxRules: 'como máximo {n} reglas',
      me_notJson: 'no es un archivo JSON',
      ff_noResp: 'la solicitud no tiene respuesta',
      ff_active: 'la respuesta aún no ha terminado',
      ff_cut: 'el teléfono solo guardó el principio del cuerpo, así que no se puede copiar entero',
      ff_undecodable: 'no se pudo descomprimir el cuerpo de la respuesta',
      requestsN: { one: '{n} solicitud', other: '{n} solicitudes' },
      shownRequestsN: { one: '{n} solicitud mostrada', other: '{n} solicitudes mostradas' },
      navTraffic: 'Tráfico',
      navColls: 'Colecciones',
      navDrafts: 'Borradores',
      segRequests: 'Solicitudes',
      tabParams: 'Parámetros',
      keysSend: 'enviar',
      closeTab: 'Cerrar pestaña',
      closeOthers: 'Cerrar las demás pestañas',
      changedMark: 'Modificada',
      changedKept: 'Modificada, el original se conserva',
      changedSaved: 'Modificada, sin guardar',
      revert: 'Restaurar',
      keptDraft: 'Guardada en Borradores',
      draftsHint: 'Aquí quedan las solicitudes que escriba o modifique mientras la pestaña del navegador esté abierta.',
      respEmpty: 'La respuesta aparecerá aquí al enviar la solicitud',
      layCol: 'Apilado',
      layRow: 'En paralelo',
      layNarrow: 'No hay suficiente espacio: amplíe la ventana',
      modeEdit: 'Editar',
      modeView: 'Ver',
      addCookie: 'Añadir cookie',
      heldNone: 'Ahora no hay nada retenido',
      heldOff: 'La intercepción está desactivada',
      coNew: 'Nueva colección',
      coImport: 'Importar',
      coExport: 'Exportar para Postman',
      coSearch: 'Buscar en las colecciones',
      coEmpty: 'Aún no hay colecciones',
      coEmptyHint: 'Guarde solicitudes del tráfico o suelte aquí un archivo de colección de Postman. Las colecciones se guardan en el teléfono.',
      coNewFolder: 'Nueva carpeta',
      coRename: 'Cambiar nombre',
      coVars: 'Variables',
      coVarsHint: 'Una solicitud puede usarlas como {{name}}.',
      coAddVar: 'Añadir variable',
      coVarsPick: 'Lo marcado se convierte en variables de «{name}». Los valores ya se han tomado de las solicitudes.',
      coVarsNone: 'Sin variables',
      coVarInUrl: '{name} en la URL',
      coVarUpdate: 'se actualizará',
      coVarsN: 'variables: {n}',
      coVarTaken: 'Ese nombre ya existe',
      coExportTitle: '¿Exportar también los valores?',
      coExportText: 'Las variables pueden contener tokens y claves. Lo escrito en las propias solicitudes va al archivo tal cual.',
      coExportWith: 'Con los valores',
      coCreate: 'Crear',
      coDelQ: '¿Eliminar «{c}»?',
      coDelColl: 'La colección se elimina del teléfono: {n}. No se puede deshacer.',
      coDelItem: 'Se elimina de la colección del teléfono con todo su contenido. No se puede deshacer.',
      coImported: 'Importada «{c}»: {n}',
      coFailed: 'El teléfono lo rechazó: {e}',
      coSaveTo: 'Guardar en una colección',
      coSaveTitle: 'Guardar en una colección',
      coReqName: 'Nombre de la solicitud',
      coWhich: 'Colección',
      coNewOpt: 'Nueva colección…',
      coAdded: 'Añadido a «{c}»: {n}',
      coSame: 'ya estaban: {n}',
      coNoBody: 'sin cuerpo completo: {n}',
      coNothing: 'Aquí no hay solicitudes HTTP que guardar',
      coSaved: 'Guardado',
      coAuth: 'Autorización: {a}',
      coNoValue: 'Sin valor para: {v}. Defínalo en las variables de la colección.',
      coErrTooMany: 'Puede haber como máximo {n} colecciones. Elimine una primero.',
      coErrTooLarge: 'Una colección puede ocupar como máximo {n} MB.',
      coErrTooManyItems: 'Una colección puede tener como máximo {n} carpetas y solicitudes.',
      coErrGone: 'La colección ya no existe.',
      coErrItemGone: 'Este elemento ya no está en la colección.',
      coErrVarName: 'El nombre no puede llevar llaves',
      coErrFormat: 'No es una colección de Postman en formato v2.1 o v2.0.',
      coErrComplex: 'El archivo de la colección está dañado o es demasiado complejo.',
      coErrStorage: 'No se pudo escribir en el almacenamiento del teléfono. Compruebe si hay espacio libre.',
      coErrNotJson: 'No es un archivo de colección (se espera JSON).',
      coVarDelText: 'Solicitudes que no se enviarán sin ella: {n}',
      coChanged: '¿Reemplazar la solicitud en el teléfono?',
      coChangedText: 'Se cambió después de que esta pestaña la leyera. Al guardar, la sustituye lo que hay en esta pestaña.',
      coFiles: 'Los archivos no se guardan en una colección de Postman: elíjalos de nuevo antes de enviar.',
      navFinds: 'Hallazgos',
      navSteps: 'Pasos',
      stepsEmptyText: 'En el teléfono, active las imágenes de la pantalla en el Resumen, pulse Iniciar y use la app. Cada paso muestra la pantalla y las solicitudes de ese momento.',
      stepsEmptyTitle: 'Aún no hay pasos',
      stepN: 'Paso {n}',
      stepBefore: 'Antes',
      stepAfter: 'Después',
      stepBackgroundN: 'En segundo plano: {n}',
      pictureProtected: 'La app no permite grabar esta pantalla',
      pictureHidden: 'La app no estaba en la pantalla',
      pictureStopped: 'La grabación ya había terminado',
      pictureGone: 'Eliminada para liberar espacio',
      stepOnScreen: 'Qué había en la pantalla',
      stepsSelectedN: 'Seleccionados: {n}',
      stepsSelectAll: 'Seleccionar todo',
      stepsDeleteTitle: { one: '¿Eliminar {n} paso?', other: '¿Eliminar {n} pasos?' },
      stepsDeleteText: 'Las imágenes también se eliminan. Las solicitudes siguen en la lista.',
      report: 'Informe',
      reportReview: 'Todo lo que se ve en estas imágenes irá al informe. Tape lo que otros no deban ver o quite la imagen.',
      reportHide: 'Ocultar tokens y contraseñas',
      reportHideOn: 'Los nombres, las direcciones y otros datos personales de las solicitudes se quedan como están.',
      reportHideOff: 'Quien abra el informe verá los tokens y las contraseñas, y podría entrar en la cuenta.',
      reportBodies: 'Cuerpos de solicitudes y respuestas',
      reportPaint: 'Tapar',
      reportTakeOut: 'Quitar la imagen',
      reportPutBack: 'Restaurar',
      reportTakenOut: 'Imagen quitada',
      reportSave: 'Guardar',
      reportHidden: 'oculto',
      reportMessages: 'Mensajes',
      goBack: 'Anterior',
      goOn: 'Siguiente',
      reportCut: 'Solo se muestra el principio, {size} en total',
      reportNoteHidden: 'Los tokens, las contraseñas y las cookies están ocultos. El mismo número indica el mismo valor.',
      reportNoteTime: 'Las imágenes y las solicitudes se relacionan solo por el tiempo: no es seguro que las enviara justo esta pantalla.',
      choose: 'Elegir',
      undo: 'Deshacer',
      done: 'Listo',
      reportPaintHint: 'Dibuje un rectángulo sobre lo que otros no deban ver.',
      reportTooBig: 'El informe es demasiado grande. Elija menos pasos.',
      findingsOff: 'La búsqueda de hallazgos está desactivada en los ajustes de la app.',
      findings: 'Hallazgos de seguridad',
      findingsNone: 'No se encontró nada',
      findingsNoneText: 'Aquí aparecerán las fugas y los puntos débiles de las solicitudes capturadas.',
      findingsSaveFalse: 'Guardar los falsos en un archivo',
      findingsNoFalse: 'Aún no hay hallazgos marcados como falsos',
      findingsOpen: 'Abiertos',
      findingsConfirmed: 'Confirmados',
      findingsNoOpen: 'No hay hallazgos abiertos',
      findingsNoOpenText: 'Los nuevos aparecerán aquí.',
      findingsNoConfirmed: 'Aún no hay hallazgos confirmados',
      findingsNoConfirmedText: 'Abra un hallazgo y toque «Confirmado» si el problema es real.',
      findingsNoFalseText: 'Abra un hallazgo y toque «Falso» si no hay ningún problema.',
      findingCheck: 'comprobar',
      findingConfirmed: 'Confirmado',
      findingFalse: 'Falso',
      findingsFalse: 'Falsos',
      findingWhy: 'Por qué importa',
      endpointsN: 'Endpoints ({n})',
      findingFix: 'Cómo corregirlo',
      findingRequests: 'Solicitudes con este hallazgo',
      findingSave: 'Guardar',
      findingSaved: 'Guardado',
      findingSavedText: 'Guardado con su solicitud. Seguirá en «Hallazgos guardados» aunque elimine el tráfico.',
      findingsSaved: 'Hallazgos guardados',
      findingUnsaveTitle: '¿Eliminar el hallazgo guardado?',
      findingUnsaveText: 'También se eliminarán las solicitudes guardadas con él.',
      findingsSavedNone: 'No hay hallazgos guardados',
      findingsSavedNoneText: 'Abra un hallazgo y toque «Guardar». Seguirá aquí aunque ya no estén su solicitud, su host o su aplicación.',
      findingRequestHeader: 'Encabezado de la solicitud',
      findingResponseHeader: 'Encabezado de la respuesta',
      riskHigh: 'Alto',
      riskMedium: 'Medio',
      riskLow: 'Bajo',
      findingsHigh: 'Altos',
      findingsMedium: 'Medios',
      findingsLow: 'Bajos',
      bodyHint: 'Cuerpo de la solicitud',
      mockResponseBodyHint: 'Cuerpo de la respuesta',
      showValue: 'Mostrar el valor',
      hideValue: 'Ocultar el valor',
      fdSecretSent: 'La app envía una clave secreta de {name}',
      fdSecretAnswer: 'Clave secreta de {name} en una respuesta',
      fdSecretWhy: 'Quien vea este tráfico puede tomar la clave y actuar en nombre del servicio: leer sus datos o gastar su dinero.',
      fdSecretFix: 'Revoque la clave, emita una nueva y guárdela solo en el servidor.',
      fdTokenElsewhere: 'El token de {host} va a otro sitio',
      fdTokenElsewhereWhy: 'Quien reciba el token puede entrar como el usuario.',
      fdTokenElsewhereFix: 'Envíe el token solo al servidor que lo emitió.',
      fdPasswordUrl: 'Contraseña en la URL',
      fdPasswordUrlWhy: 'Las URL quedan en los registros del servidor, y la contraseña con ellas.',
      fdPasswordUrlFix: 'Envíe la contraseña en el cuerpo de una solicitud POST.',
      fdTokenUrl: 'Token de acceso en la URL',
      fdTokenUrlWhy: 'Las URL quedan en registros e historiales. Quien las lea allí entra en la cuenta.',
      fdTokenUrlFix: 'Envíe el token en el encabezado Authorization.',
      fdCleartextLogin: 'Inicio de sesión sin cifrar',
      fdCleartextLoginWhy: 'Cualquiera en la misma red Wi-Fi ve la contraseña o la sesión y puede entrar como el usuario.',
      fdCleartext: 'Solicitudes sin cifrar',
      fdCleartextWhy: 'Cualquiera en la misma red Wi-Fi puede leerlas y cambiarlas.',
      fdPersonalClear: 'Datos personales sin cifrar',
      fdPersonalClearWhy: 'Cualquiera en la misma red Wi-Fi puede leer el teléfono, el nombre o la fecha de nacimiento del usuario.',
      fdCleartextFix: 'Pase a HTTPS y desactive HTTP sin cifrar en la app.',
      fdJwtUnsigned: 'Token sin firma',
      fdJwtGuessable: 'Token con una clave fácil de adivinar: {key}',
      fdJwtForgeWhy: 'Cualquiera puede crear un token así para cualquier usuario y entrar con él.',
      fdJwtForgeFix: 'Firme los tokens con una clave larga y aleatoria y rechace los que no tengan firma.',
      fdJwtLong: { one: 'El token es válido {n} día', other: 'El token es válido {n} días' },
      fdJwtForever: 'El token nunca caduca',
      fdJwtLongWhy: 'Un token robado seguirá funcionando todo ese tiempo.',
      fdJwtLongFix: 'Emita tokens de minutos u horas y renuévelos con un refresh token.',
      fdPasswordAnswer: 'Contraseña en una respuesta',
      fdPasswordAnswerWhy: 'El servidor nunca debería devolver una contraseña, ni siquiera como hash: un hash se puede descifrar.',
      fdPasswordAnswerFix: 'Quite este campo de la respuesta.',
      fdClientTrusted: 'La app decide «{field}» por sí misma',
      fdClientTrustedWhy: 'Si el servidor se lo cree, cualquiera puede poner su propio valor. Cámbielo en la solicitud y mire qué hace el servidor.',
      fdClientTrustedFix: 'Calcule el valor en el servidor e ignore el que llega.',
      fdObjectId: 'Acceso por número: {name}',
      fdObjectIdWhy: 'Si el servidor no comprueba el dueño, otro número abre datos ajenos. Pruébelo con dos cuentas suyas.',
      fdObjectIdFix: 'Compruebe en el servidor que el registro es del usuario.',
      fdSharedLogin: 'Un mismo usuario para todos: {login}',
      fdSharedLoginWhy: 'La app inicia sesión con su propia cuenta. Cualquiera puede sacar esta contraseña de la app y usar el servidor en su nombre.',
      fdSharedLoginFix: 'Quite la contraseña de la app, cámbiela en el servidor y dé acceso a cada usuario por separado.',
      fdUrlPhone: 'Número de teléfono en la URL',
      fdUrlEmail: 'Correo en la URL',
      fdUrlPersonWhy: 'Las URL quedan en los registros de servidores y proxies, y es fácil poner otro número o correo. Compruebe con dos cuentas suyas qué responde el servidor.',
      fdUrlPersonFix: 'Envíelo en el cuerpo de la petición y compruebe en el servidor quién pregunta.',
      fdLookupPhone: 'Se busca a una persona por teléfono',
      fdLookupEmail: 'Se busca a una persona por correo',
      fdLookupWhy: 'Si el servidor responde a cualquier número o correo, se pueden reunir datos ajenos probando. Pruébelo con dos cuentas suyas.',
      fdLookupFix: 'Devuelva solo los datos del usuario que inició sesión.',
      fdServerError: 'El error revela detalles internos: {what}',
      fdServerErrorWhy: 'Muestra cómo están hechos el código y la base de datos, y eso facilita un ataque.',
      fdServerErrorFix: 'Responda con un mensaje general y deje los detalles en el registro del servidor.',
      fdDatabase: 'Dirección de la base de datos con su contraseña',
      fdDatabaseWhy: 'Quien la vea puede entrar en la base de datos y leer o cambiar todo, si está abierta a internet.',
      fdDatabaseFix: 'Cambie la contraseña, guarde la dirección solo en el servidor y cierre la base de datos a conexiones externas.',
      fdServerFile: 'El servidor entrega un archivo propio: {what}',
      fdServerFileWhy: 'Los archivos del servidor no son para los usuarios. Uno así suele significar que se pueden leer otros, también con contraseñas.',
      fdServerFileFix: 'No forme rutas de archivos con lo que envía la app y compruebe que el código se ejecute y no se envíe como texto.',
      fdJavaObject: 'La app envía un objeto Java',
      fdJavaObjectWhy: 'Si el servidor lo desempaqueta sin comprobarlo, un objeto modificado puede hacer que ejecute código ajeno.',
      fdJavaObjectFix: 'Envíe datos simples, como JSON. Si necesita objetos Java, permita solo clases conocidas.',
      fdInternal: 'Dirección interna en una respuesta',
      fdInternalWhy: 'Muestra cómo está hecha la red detrás del servidor.',
      fdInternalFix: 'Entregue solo direcciones públicas.',
      fdVersion: 'El servidor dice su versión: {version}',
      fdVersionWhy: 'Los fallos conocidos de esa versión son fáciles de encontrar.',
      fdVersionFix: 'Oculte la versión en la configuración del servidor.',
      fdCard: 'Número de tarjeta completo en una respuesta',
      fdCardWhy: 'Quien reciba la respuesta recibe el número de la tarjeta.',
      fdCardFix: 'Envíe solo los últimos cuatro dígitos.',
      fdTrackerEmail: 'El correo electrónico va a analítica',
      fdTrackerPhone: 'El número de teléfono va a analítica',
      fdTrackerLocation: 'La ubicación va a analítica',
      fdTrackerIban: 'El número de cuenta bancaria va a analítica',
      fdTrackerWhy: 'Otra empresa recibe datos personales del usuario, a menudo sin que lo sepa.',
      fdTrackerFix: 'No los envíe o use un identificador aleatorio en su lugar.',
      secRulesTitle: 'Reglas de seguridad',
      secRulesNone: 'Aún no hay reglas',
      rulesBuiltin: 'Reglas integradas',
      rulesBuiltinNote: 'Con estas reglas trabaja el analizador. No se pueden editar, pero puede desactivarlas o crear la suya a partir de cualquiera.',
      ruleNotReported: 'Nivel bajo: desactivada hasta que la actives.',
      rulesSearchHint: 'Nombre, id, patrón o campo',
      ruleDeleted: 'Regla eliminada',
      copyIt: 'Copiar',
      ruleMakeOwn: 'Crear la mía a partir de ella',
      rulesNoneText: 'Añada una regla o importe un conjunto compartido para revisar el tráfico con sus patrones.',
      ruleAdd: 'Añadir regla',
      ruleTitleLabel: 'Título del hallazgo',
      ruleLevel: 'Nivel',
      rulePatternKind: 'Coincidencia',
      ruleContains: 'Contiene',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Ignorar mayúsculas',
      ruleWhere: 'Dónde buscar',
      ruleWhereHint: 'Déjelo vacío para buscar en todo.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'Cabeceras de petición',
      ruleWhereReqBody: 'Cuerpo de petición',
      ruleWhereRespHeader: 'Cabeceras de respuesta',
      ruleWhereRespBody: 'Cuerpo de respuesta',
      ruleHost: 'Host (opcional)',
      ruleMethod: 'Método (opcional)',
      ruleWhyLabel: 'Por qué importa (opcional)',
      ruleFixLabel: 'Cómo solucionarlo (opcional)',
      ruleDelete: 'Eliminar',
      ruleNeedsPattern: 'Una regla necesita título y patrón',
      rulesMine: 'Mis reglas',
      rulesOnN: 'Activas ({n})',
      rulesOffN: 'Inactivas ({n})',
      rulesCount: '{on} de {n} activas',
      rulesShown: '{n} de {all}',
      rulesMoreN: 'Mostrar más ({n})',
      rulesSort: 'Ordenar',
      rulesSortId: 'Por número',
      rulesSortName: 'Por nombre',
      rulesSortLevel: 'Primero nivel alto',
      ruleBasedOn: 'Basada en {id}',
      ruleBasedOnText: 'La comprobación es la misma que en la regla integrada, con sus condiciones. El título, el nivel, el host, el método y las listas de abajo son suyos.',
      ruleWordsHint: 'Separadas por comas. Vacío: como en la regla integrada.',
      ruleNeedsTitle: 'Una regla necesita título',
      ruleBuiltinOn: '{id} sigue activa y encontrará lo mismo',
      ruleTurnOff: 'Desactivar',
      rulesImport: 'Importar',
      rulesExport: 'Exportar',
      rulesBadFile: 'Ese archivo no es una lista de reglas',
      rulesNoNew: 'Sin reglas nuevas',
      rulesImported: { one: '{n} regla añadida', other: '{n} reglas añadidas' },
      allHostsN: 'Todos ({n})',
      noMatches: 'Sin coincidencias',
      regexGroupUnclosed: 'El paréntesis ( no está cerrado',
      regexGroupUnopened: 'Sobra un paréntesis )',
      regexClassUnclosed: 'El corchete [ no está cerrado',
      regexNothingToRepeat: 'No hay nada antes que repetir',
      regexLookAround: '(?=…), (?!…) y (?<=…) no se admiten',
      regexBackReference: 'Las referencias a grupos, como \\1, no se admiten',
      regexEscape: 'Secuencia desconocida después de \\',
      regexTooBig: 'El patrón es demasiado grande',
      regexBad: 'Error en la regex: {reason}',
      regexAt: '{what}, carácter {n}',
    },
    'pt-BR': {
      loginTitle: 'Modo desktop',
      loginText: 'Digite o código de 6 dígitos do HttpSapsan no celular (Configurações → Modo desktop).',
      codeLabel: 'Código',
      signIn: 'Entrar',
      codeLen: 'O código tem 6 dígitos.',
      wrongCode: 'Código errado. Tentativas restantes: {n}.',
      wrongCodeNoN: 'Código errado.',
      rotated: 'O código foi trocado após muitas tentativas erradas. Pegue o novo código no celular.',
      sessionEnded: 'A sessão terminou. Digite o código do celular para entrar de novo.',
      tooMany: 'Muitas tentativas. Aguarde um minuto e tente de novo.',
      loginFailed: 'Falha no login (HTTP {n}).',
      noConn: 'Sem conexão com o celular',
      connecting: 'Conectando…',
      capturing: 'Capturando',
      stopped: 'Captura parada',
      paused: 'Atualizações pausadas',
      liveTitle: 'Ao vivo: a lista é atualizada conforme as requisições acontecem',
      logout: 'Sair',
      exportBtn: 'Exportar',
      exportHar: 'Exportar HAR',
      harAll: 'Todas as requisições ({n})',
      harFiltered: 'Filtradas ({n})',
      harPreparing: 'Preparando o HAR…',
      harFailed: 'Falha ao exportar HAR',
      postmanNode: 'Exportar para o Postman…',
      postmanTitle: 'Exportar para o Postman',
      postmanName: 'Nome da coleção',
      postmanPerEp: 'Uma requisição por endpoint',
      postmanPerEpHint: 'Um endpoint é o mesmo método e caminho; fica a chamada mais recente, com a resposta como exemplo.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'Todas as requisições',
      postmanFilteredWhat: 'Requisições filtradas',
      postmanPreparing: 'Preparando a coleção do Postman…',
      postmanFailed: 'Falha ao exportar para o Postman',
      exportAction: 'Exportar',
      cancel: 'Cancelar',
      theme_phone: 'Tema: como no celular',
      theme_auto: 'Tema: sistema',
      theme_light: 'Tema: claro',
      theme_dark: 'Tema: escuro',
      theme_warm: 'Tema: escuro quente',
      theme_dracula: 'Tema: Dracula',
      appearance: 'Aparência: tema e idioma',
      themeHead: 'Tema',
      themePhone: 'Como no celular',
      themeAuto: 'Sistema',
      themeLight: 'Claro',
      themeDark: 'Escuro',
      themeWarm: 'Escuro quente',
      themeDracula: 'Dracula',
      langHead: 'Idioma',
      langAuto: 'Idioma do navegador',
      searchPh: 'Filtro: método, host, caminho, status, app…',
      app: 'App',
      noApp: 'App desconhecido',
      sentApp: 'Enviado pelo HttpSapsan',
      treeTitle: 'Apps',
      treeSearch: 'Encontrar app, host ou endpoint',
      treeCollapse: 'Recolher tudo',
      treeExpandAll: 'Expandir tudo',
      treeNothing: 'Nada encontrado',
      treeWaiting: 'Os apps aparecem aqui com o tráfego deles',
      treeFilter: 'Mostrar só isto',
      treeUnfilter: 'Mostrar tudo',
      treeExpand: 'Expandir',
      treeFold: 'Recolher',
      copyName: 'Copiar nome',
      treeResize: 'Arraste para redimensionar a árvore',
      moreActions: 'Mais ações',
      selectedN: 'Selecionadas: {n}',
      selectedWhat: 'Requisições selecionadas',
      clearBtn: 'Limpar todas as requisições',
      deleteShown: 'Excluir exibidas ({n})',
      deleteShownQ: 'Excluir {n}?',
      clearTitle: 'Limpar todas as requisições?',
      clearConfirm: 'Elas também somem do celular. As requisições fixadas ficam.',
      clearAction: 'Limpar',
      cleared: 'Limpo',
      clearFailed: 'Não foi possível limpar (HTTP {n}).',
      deleteTitle: 'Excluir requisições?',
      deleteConfirm: 'Serão excluídas aqui e no celular: {n}.',
      deleteAction: 'Excluir',
      deleteOne: 'Excluir',
      deleteN: 'Excluir ({n})',
      deleted: 'Excluído',
      deletedN: 'Excluídas: {n}',
      deleteFailed: 'Não foi possível excluir (HTTP {n}).',
      wrapTitle: 'Quebrar linhas longas',
      indentN: 'Recuo {n}',
      indentTitle: 'Recuo do JSON: 2 ou 4 espaços',
      highlightAll: 'Destacar tudo',
      graphqlQuery: 'Consulta GraphQL',
      onlyDecrypted: 'Só descriptografadas',
      errors: 'Erros',
      reset: 'Redefinir',
      resetFilters: 'Redefinir filtros',
      shownOf: '{a} de {b}',
      colApp: 'App',
      colMethod: 'Método',
      colStatus: 'Status',
      colSize: 'Tamanho',
      pinned: 'Fixadas',
      allRequests: 'Todas as requisições',
      waiting: 'Aguardando tráfego…',
      waitingHint: 'Inicie a captura no HttpSapsan no celular: as requisições aparecem aqui conforme acontecem.',
      noMatch: 'Nada corresponde ao filtro',
      noMatchHint: 'Requisições ocultas pelo filtro: {n}.',
      newAbove: '↑ Novas: {n}',
      notDecrypted: 'Não descriptografado',
      metaOnly: 'Só metadados',
      certRejectedPinned: 'O app rejeitou o certificado do HttpSapsan{r}, embora ele esteja no repositório do sistema: provavelmente o app faz pinning de certificados. O host agora passa sem descriptografia, só metadados.',
      handshakeDropped: 'O app fechou a conexão durante o handshake TLS{r} sem recusar o certificado. Navegadores costumam cancelar requisições assim; se o app continuar fazendo isso neste host, o host passará sem descriptografia.',
      certRejected: 'O app não confia no certificado do HttpSapsan no repositório do usuário{r}. Desde o Android 7 a maioria dos apps confia só em certificados do sistema, a menos que permitam os do usuário; alguns também fazem pinning. O host agora passa sem descriptografia, só metadados.',
      certRejectedMissing: 'O app rejeitou o certificado do HttpSapsan{r}: ele não está instalado no celular, então nenhum app confia nele. Instale-o pelo HttpSapsan no celular. O host agora passa sem descriptografia, só metadados.',
      errUnreachable: 'Não foi possível acessar o servidor:{r}',
      errUpstream: 'Upstream:{r}',
      errTimeout: 'Tempo de conexão esgotado',
      icClientGone: "O app parou de esperar enquanto a requisição estava retida; ela não foi enviada",
      icRepeatAborted: "Interrompida pelo HttpSapsan: a mesma requisição foi interrompida há pouco",
      icStoppedBefore: "A captura parou antes de a requisição ser retida; ela não foi enviada",
      icAborted: "Interrompida pela retenção do HttpSapsan: a requisição não foi enviada",
      icStoppedHeld: "A captura parou enquanto a requisição estava retida; ela não foi enviada",
      unitB: 'B',
      unitKB: 'KB',
      unitMB: 'MB',
      unitMs: 'ms',
      unitS: 's',
      tcpConn: 'Conexão TCP',
      errShort: 'ERRO',
      selectHint: 'Selecione uma requisição para ver os detalhes',
      keysSelect: 'selecionar',
      keysOpen: 'abrir',
      keysSearch: 'pesquisar',
      tabRequest: 'Requisição',
      tabResponse: 'Resposta',
      tabFrames: 'Frames',
      copyUrl: 'Copiar URL',
      copyCurl: 'Copiar como cURL',
      exportOne: 'Exportar HAR',
      close: 'Fechar',
      gone: 'Esta requisição não existe mais no celular.',
      unavailable: 'Indisponível: o HttpSapsan no celular ainda não oferece suporte a isso. Atualize-o.',
      loadFailed: 'Não foi possível carregar: {e}',
      loading: 'Carregando…',
      connection: 'Conexão',
      noTls: 'sem TLS',
      clientAddr: 'Cliente {a}',
      serverAddr: 'Servidor {a}',
      kTiming: 'Tempos',
      timeSend: 'Envio',
      timeWait: 'Espera',
      timeReceive: 'Recebimento',
      connReused: 'A conexão já estava aberta',
      started: 'Início',
      duration: 'Duração',
      sentBytes: 'Enviado: {n} B',
      receivedBytes: 'Recebido: {n} B',
      error: 'Erro',
      pinnedYes: 'Fixada',
      st_active: 'Em andamento',
      st_done: 'Concluída',
      st_error: 'Erro',
      c1xx: 'Informativo',
      c2xx: 'Sucesso',
      c3xx: 'Redirecionamento',
      c4xx: 'Erro do cliente',
      c5xx: 'Erro do servidor',
      requestLine: 'Linha de requisição',
      query: 'Parâmetros de consulta',
      headers: 'Cabeçalhos',
      cookies: 'Cookies',
      body: 'Corpo',
      noHeaders: 'Sem cabeçalhos',
      noResponse: 'Ainda sem resposta',
      ndTunnel: 'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. Normalmente o app não confia em um certificado do usuário; ele também pode fazer pinning de certificados, ou o host está na lista de exclusão.',
      ndTunnelPinned: 'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. O certificado está no repositório do sistema, então provavelmente o app faz pinning de certificados, ou o host está na lista de exclusão.',
      ndTunnelMissing: 'Esta conexão TLS passou sem descriptografia, então os cabeçalhos e o corpo não ficam visíveis, só os metadados. O certificado do HttpSapsan não está instalado no celular, então os apps não confiam nele; o host também pode estar na lista de exclusão.',
      ndTls: 'A conexão foi descriptografada, mas não transporta HTTP, então não há cabeçalhos para mostrar.',
      ndTcp: 'Esta é uma conexão TCP simples, não HTTP: só o tamanho é registrado.',
      m_format: 'Formato',
      m_tree: 'Árvore',
      m_text: 'Texto',
      m_hex: 'Hex',
      m_image: 'Imagem',
      m_proto: 'Protobuf',
      pbGuessed: 'O Content-Type não indica protobuf: o corpo é lido como protobuf porque é analisado como tal.',
      pbNoSchema: 'Sem esquema: só números de campo e tipos de wire.',
      pbMessage: 'Mensagem {n}',
      pbFields: '{n} campos',
      pbTrailers: 'Trailers',
      pbCompressed: 'compactado, não foi possível descompactar',
      pbFlag: 'protobuf',
      growing: 'ainda chegando',
      growingTitle: 'A resposta ainda está chegando: {n} até agora. Atualize para ver o resto.',
      refreshBody: 'Atualizar',
      decoded: 'decodificado',
      truncated: 'truncado',
      decodedTitle: 'Descompactado conforme o Content-Encoding',
      truncatedTitle: 'O celular guardou só o início deste corpo',
      emptyBody: 'Corpo vazio',
      searchBody: 'Pesquisar no corpo',
      prevMatch: 'Resultado anterior (Shift+Enter)',
      nextMatch: 'Próximo resultado (Enter)',
      hitsMore: 'mais {n} fora da exibição',
      copyBody: 'Copiar corpo',
      m_parts: 'Partes',
      saveBody: 'Salvar o corpo como arquivo',
      savePart: 'Salvar esta parte',
      saveTrunc: 'Só o início foi salvo: o celular guardou parte deste corpo',
      noParts: 'Não foi possível encontrar as partes deste corpo multipart',
      moreBytes: '… mais {n} bytes',
      moreItems: '… mais {n}',
      bigPlain: 'O corpo é grande, então é exibido sem destaque.',
      imageFailed: 'Não foi possível exibir a imagem',
      items: '{n} itens',
      keys: '{n} chaves',
      frames: 'Frames: {n}',
      lastFrames: 'exibindo os últimos {n}',
      noFrames: 'Nenhum frame ainda',
      copied: 'Copiado',
      curlBodyFile: 'cURL copiado. Salve o corpo binário à parte como body.bin',
      copyFailed: 'Não foi possível copiar',
      curlNone: 'Sem cURL para esta requisição',
      newRequest: 'Nova requisição',
      paneDetails: 'Detalhes',
      noDrafts: 'Nenhum rascunho',
      replay: 'Repetir',
      replayTitle: 'Enviar esta requisição de novo, sem alterações',
      clone: 'Clonar',
      copyPrefix: 'Cópia',
      closeDraft: 'Fechar rascunho',
      tooManyDrafts: 'Primeiro exclua os rascunhos desnecessários em "Rascunhos" (no máximo 50).',
      methodLabel: 'Método',
      customMethod: 'Outro…',
      methodPh: 'MÉTODO',
      send: 'Enviar',
      sending: 'Enviando…',
      sentAs: 'Enviada, requisição nº {n}',
      openSent: 'Abrir',
      http1Only: 'Só HTTP/1.1',
      http1Title: 'Não oferecer HTTP/2 ao servidor',
      addParam: 'Adicionar parâmetro',
      addHeader: 'Adicionar cabeçalho',
      addField: 'Adicionar campo',
      hName: 'Nome',
      hValue: 'Valor',
      hKey: 'Chave',
      hOn: 'Enviar este cabeçalho',
      remove: 'Remover',
      b_none: 'Nenhum',
      b_text: 'Texto',
      b_json: 'JSON',
      b_form: 'Formulário',
      noBody: 'A requisição não tem corpo',
      formatJson: 'Formatar',
      jsonError: 'JSON inválido: {e}',
      jsonJump: ' (clique para ir até lá)',
      noCt: 'Sem cabeçalho Content-Type.',
      addCt: 'Adicionar {v}',
      binBody: 'Corpo binário, {n} bytes (não editável)',
      binSent: 'Ele é enviado como está.',
      dropBody: 'Remover corpo',
      b_mp: 'Formulário (multipart)',
      pickFile: 'Escolher arquivo',
      pickFileTitle: 'Enviar um arquivo como corpo; você também pode soltá-lo aqui',
      fileTooBig: 'O arquivo é grande demais: o limite é {n}.',
      fileReadErr: 'Não foi possível ler o arquivo.',
      fileBody: 'Arquivo {f}, {n} bytes',
      asText: 'Editar como texto',
      addTextField: 'Adicionar campo de texto',
      addFileField: 'Adicionar campo de arquivo',
      replaceFile: 'Substituir',
      noFileName: 'sem nome de arquivo',
      mpAuto: 'O cabeçalho Content-Type com o boundary é definido automaticamente.',
      mpEmpty: 'Nenhum campo. Adicione um campo de texto ou de arquivo, ou solte arquivos aqui.',
      lostBody: 'O corpo ({n} bytes) era grande demais para ser mantido ao recarregar a página.',
      bodyTrunc: 'O celular guardou só o início do corpo capturado: ele é enviado encurtado.',
      crlf: 'CRLF',
      crlfTitle: 'Enviar quebras de linha como \\r\\n (necessário para multipart)',
      hostDiff: 'O cabeçalho Host ({h}) é diferente do host na URL ({u}).',
      clAuto: 'O Content-Length é definido pelo celular a partir do corpo.',
      hasCtrl: 'Contém caracteres invisíveis ou que mudam a direção do texto:',
      badMethod: 'O método só pode conter letras latinas.',
      badUrl: 'A URL deve começar com http:// ou https:// e indicar um host.',
      badUrlSpace: 'A URL contém um espaço ou um caractere de controle. Codifique-o: um espaço é %20.',
      badHost: 'O endereço não é válido: verifique o host e a porta.',
      varsNeedColl: 'Variáveis entre chaves duplas só funcionam em requisições de uma coleção.',
      hostH2: 'Por HTTP/2 o celular pega o host da URL (:authority), então este cabeçalho Host não é enviado. Marque "Só HTTP/1.1" para enviá-lo.',
      sendFailed: 'Não foi possível enviar: {e}',
      sendBad: 'O celular recusou a requisição: verifique o método e a URL.',
      sendTooBig: 'A requisição é grande demais (mais de 48 MB).',
      sendForbidden: 'Recusado (HTTP 403): abra esta página no endereço que o HttpSapsan mostra.',
      sendHttp: 'Não foi possível enviar (HTTP {n}).',
      replaying: 'Enviando…',
      sentChip: 'Enviadas',
      typeAll: 'Tudo',
      ft_text: 'Texto',
      ft_image: 'Imagem',
      ft_media: 'Mídia',
      ft_binary: 'Binário',
      colType: 'Tipo',
      kServer: 'Servidor',
      tlsYes: 'sim',
      // Intercept (held requests).
      icInd: { one: 'Interceptação: {n} retida', other: 'Interceptação: {n} retidas' },
      auto_forward: 'deixar passar sem mudanças',
      auto_synthetic: 'recusar com 502',
      auto_abort: 'fechar a conexão',
      heldHead: 'Retidas',
      heldHint: 'Clique em uma requisição para alterá-la antes que ela saia',
      notifyBtn: 'Notificações',
      notifyTitle: 'Mostrar uma notificação do sistema quando uma requisição for retida com esta aba em segundo plano',
      notifyGranted: 'Notificações ligadas.',
      notifyDenied: 'As notificações desta página estão bloqueadas nas configurações do navegador.',
      rulesBtn: 'Regras',
      rulesTitle: 'Regras de interceptação (só leitura: mudam no celular)',
      forwardAll: 'Deixar passar todas',
      forwardAllTitle: 'Enviar sem mudanças todas as requisições retidas',
      heldForward: 'Deixar passar',
      heldDrop: 'Recusar',
      heldForwardTitle: 'Enviar sem mudanças',
      heldDropTitle: 'Responder ao app com 502 Bad Gateway; o servidor não recebe nada',
      heldOpenTitle: 'Abrir no editor para alterar',
      secLeft: '{s} s',
      autoIn_forward: 'passa em {s} s',
      autoIn_synthetic: 'recusa em {s} s',
      autoIn_abort: 'fecha em {s} s',
      o_forwarded: 'liberada',
      o_modified: 'enviada com mudanças',
      o_synthetic: 'recusada (resposta {n})',
      o_aborted: 'conexão fechada',
      o_autoForwarded: 'liberada pelo temporizador',
      o_autoSynthetic: 'recusada pelo temporizador (resposta {n})',
      o_autoAborted: 'fechada pelo temporizador',
      o_clientGone: 'o app parou de esperar',
      o_released: 'liberada sem mudanças',
      o_notHeld: 'não retida',
      o_repeatDropped: 'recusada como repetição',
      decidedPhone: 'Já decidido no celular: {o}.',
      decidedWeb: 'Já decidido em outra aba: {o}.',
      decidedSystem: 'Já decidido: {o}.',
      decidedReleased: 'Liberada sem mudanças: a interceptação foi desligada ou a requisição foi apagada no celular.',
      heldSentUnchanged: 'Liberada sem mudanças: suas edições não foram enviadas. Elas continuam aqui para enviar como cópia.',
      clientGone: 'O app não espera mais a resposta, então a requisição não foi enviada.',
      heldNoLonger: 'A requisição não está mais retida.',
      notHeldBecause: 'não retida: {r}',
      nh_no_observer: 'ninguém estava olhando',
      nh_queue_full: 'requisições demais retidas ao mesmo tempo',
      nh_app_host_full: 'retidas demais para este app e host',
      nh_bytes_full: 'os corpos retidos ocuparam toda a memória reservada',
      nh_body_too_large: 'o corpo passa do limite',
      nh_body_unbounded: 'o corpo não tem fim conhecido',
      nh_body_slow: 'o corpo chegou devagar demais',
      nh_excluded: 'este tipo não é interceptado (gRPC, SSE, CONNECT)',
      by_phone: 'no celular',
      by_web: 'pela web',
      by_timer: 'pelo temporizador',
      by_system: 'pelo HttpSapsan',
      heldFor: 'retida {d}',
      notifHeld: 'Requisição retida',
      rulesHead: 'Regras de interceptação',
      rulesNone: 'Ainda não há regras: nada é retido.',
      ruleUnknownApp: 'app desconhecido',
      ruleHold: 'Reter',
      ruleSkip: 'Ignorar',
      ruleAnyMethod: 'qualquer método',
      ruleAnyHost: 'qualquer host',
      ruleAnyApp: 'qualquer app',
      ruleHttpsOnly: 'só HTTPS',
      ruleOff: 'desligada',
      icTimer: 'Temporizador {s} s, depois: {a}',
      icQuic: 'O QUIC fica bloqueado enquanto a interceptação está ligada, e os apps voltam ao TCP.',
      icNoQuic: 'O QUIC não está bloqueado: requisições por HTTP/3 passam sem retenção.',
      icReadOnly: 'As regras mudam no celular.',
      icSwitch: 'Interceptação',
      releasedN: 'Liberadas: {n}',
      heldDone: 'Pronto',
      heldInvalid: 'O celular recusou a mudança: {e}',
      heldTab: 'Retida',
      heldHostFixed: 'Só o caminho e a query podem mudar: o esquema, o host e a porta continuam como estavam.',
      modForward: 'Editar e deixar passar',
      modForwardTitle: 'Enviar com as mudanças feitas aqui',
      drop502: 'Recusar (502)',
      dropAbort: 'Fechar a conexão',
      extend15: '+15 s',
      extendTitle: 'Reter por mais 15 s. Apps com OkHttp costumam desistir depois de uns 7 s de espera, seja qual for o temporizador.',
      sendCopy: 'Enviar uma cópia',
      sendCopyTitle: 'Envia o que está no editor agora como uma nova requisição do celular',
      stHeld: 'pausa',
      openHeld: 'Abrir no editor',
      kIntercept: 'Interceptação',
      origRequest: 'Requisição original (antes da mudança)',
      // Mocks and rewrites.
      mkBtn: 'Mocks',
      mkBtnTitle: 'Mocks e reescritas: responder no lugar do servidor, mudar requisições e respostas',
      mkTitle: 'Mocks e reescritas',
      mkInd: { one: 'Mocks: {n} regra', other: 'Mocks: {n} regras' },
      mkIndTitle: 'As regras de mock estão ligadas e mudam o tráfego ao vivo. Clique para vê-las.',
      mkChip: 'Mocks',
      mkEnabled: 'Mocks ligados',
      mkEnabledTitle: 'O interruptor de todas as regras. Ao contrário da interceptação, os mocks continuam ligados quando a captura recomeça.',
      mkStateOn: 'ativos',
      mkStateIdle: 'nenhuma regra ligada',
      mkStateOff: 'desligados',
      mkNew: 'Nova regra',
      mkNewRule: 'Nova regra',
      mkUnsaved: 'não salva',
      mkImport: 'Importar',
      mkImportAdd: 'Importar e somar às regras',
      mkImportReplace: 'Importar no lugar de todas as regras',
      mkExport: 'Exportar para JSON',
      mkEmpty: 'Ainda não há regras. Crie uma, ou abra uma requisição e escolha "Criar um mock desta resposta" no menu dela.',
      mkNoSel: 'Escolha uma regra à esquerda',
      mkOrderHint: 'A ordem importa: para cada tipo de mudança vale a primeira regra ligada que combina.',
      mkNotHere: 'As regras nunca mexem no tráfego do próprio HttpSapsan, em hosts ignorados (sem descriptografia), em handshakes de WebSocket nem em CONNECT. Com os mocks ligados, o QUIC fica bloqueado e os apps usam TCP.',
      mkRuleOn: 'Regra ligada',
      mkUp: 'Subir',
      mkDown: 'Descer',
      mkHitsTitle: 'Combinações: {n}. Última vez: {t}.',
      mkHitsNever: 'Ainda não combinou.',
      mkShadowed: 'Sem efeito: “{r}” vem antes para as mesmas requisições',
      mkShadowedMock: 'Sem efeito: o mock “{r}” responde a essas requisições',
      mkBypass: 'Em alguns ou em todos os apps, estes hosts passam sem descriptografia (exclusão), então a regra não se aplica ali: {h}',
      mkName: 'Nome',
      mkNamePh: 'Opcional: aparece na lista',
      mkAction: 'O que faz',
      act_mock: 'Simular a resposta',
      act_rewriteResponse: 'Reescrever a resposta',
      act_rewriteRequest: 'Reescrever a requisição',
      actShort_mock: 'Mock',
      actShort_rewriteResponse: 'Resposta',
      actShort_rewriteRequest: 'Requisição',
      actHint_mock: 'O HttpSapsan responde sozinho: o servidor não é chamado. Uma regra de interceptação ainda retém a requisição antes.',
      actHint_rewriteResponse: 'A requisição vai ao servidor; a resposta dele é mudada no caminho de volta.',
      actHint_rewriteRequest: 'A requisição é mudada antes de ir ao servidor. A interceptação e as outras regras veem a requisição já mudada.',
      mkMatch: 'Quais requisições',
      mkHosts: 'Hosts',
      mkHostsPh: 'api.example.com, *.example.com (vazio: qualquer host)',
      mkMethods: 'Métodos',
      mkMethodsPh: 'GET, POST (vazio: qualquer um)',
      mkPath: 'Caminho',
      mkPathPrefix: 'começa com',
      mkPathGlob: 'máscara com *',
      mkPathPh: '/v1/users (vazio: qualquer caminho)',
      mkQuery: 'Parâmetro de query',
      mkQueryName: 'Nome',
      mkQueryValue: 'Valor (vazio: qualquer um, * permitido)',
      mkApps: 'Apps',
      mkAppsPh: 'nomes de pacote (vazio: qualquer app; ? para tráfego sem app)',
      mkAppsSeen: 'Adicionar um app da captura',
      mkAppsNone: 'Ainda não há apps na captura.',
      mkResponse: 'Resposta',
      mkRequest: 'Requisição',
      mkStatus: 'Status',
      mkStatusKeep: 'sem mudança',
      mkStatusMockHint: 'De 200 a 599; vazio significa 200.',
      mkStatusHint: 'De 200 a 599; vazio mantém o status do servidor.',
      mkHeadersHint: 'O HttpSapsan define o Content-Length. O Content-Type é detectado pelo texto ou pelo arquivo quando não é definido aqui.',
      mkHeaderOps: 'Mudanças de cabeçalhos',
      mkOp: 'Mudança',
      op_set: 'Definir',
      op_add: 'Adicionar',
      op_remove: 'Remover',
      mkAddChange: 'Adicionar uma mudança',
      mkHeaderOpsHint: 'Definir troca todos os cabeçalhos com esse nome, Adicionar inclui mais um, Remover tira todos. Content-Length, Transfer-Encoding e cabeçalhos hop-by-hop são definidos pelo HttpSapsan.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding e cabeçalhos hop-by-hop não podem ser mudados.',
      mkMethod: 'Método',
      mkMethodKeep: 'sem mudança',
      mkNewPath: 'Novo caminho',
      mkNewPathPh: '/v2/users (sem query; vazio: sem mudança)',
      mkQueryOps: 'Mudanças de parâmetros de query',
      mkAddParam: 'Adicionar um parâmetro',
      bk_keep: 'Sem mudança',
      bk_empty: 'Vazio',
      bk_inline: 'Texto',
      bk_file: 'Arquivo',
      bk_findReplace: 'Localizar e substituir',
      mkBodyEmpty: 'A resposta não tem corpo.',
      mkBodyKeep: 'O corpo vai como está.',
      mkInlineSize: '{s} de {n}',
      mkInlineOver: 'Mais de {n}: salve como arquivo.',
      mkToFile: 'Salvar como arquivo',
      mkInlineHint: 'Enviado como texto UTF-8. Para dados binários ou corpos acima de 1 MB use um arquivo.',
      mkWholeHint: 'Substitui o corpo inteiro. Uma resposta comprimida é enviada sem compressão.',
      mkBinary: 'Corpo binário, {n}',
      mkReplaceText: 'Todas as regras do celular são substituídas pelas do arquivo, e os arquivos de corpo das regras removidas são apagados.',
      mkBinToText: 'Substituir por texto',
      mkPick: 'Escolher um arquivo',
      mkPickOther: 'Escolher outro arquivo',
      mkDrop: 'ou solte aqui (até {n})',
      mkUploading: 'Enviando: {p}%',
      mkUploadFail: 'Não foi possível enviar o arquivo: {e}',
      mkFileTooBig: 'O arquivo é maior que {n}.',
      mkNoSpace: 'Os arquivos de corpo já ocupam {n} no celular: apague algumas regras antes.',
      mkFileHint: 'Enviado do armazenamento do celular conforme é lido, nunca carregado inteiro. Content-Type e Content-Length vêm do arquivo se não forem definidos acima.',
      mkUseFileType: 'Usar o tipo do arquivo: {type}',
      mkFileReqHint: 'Enviado do armazenamento do celular no lugar do corpo da requisição.',
      mkFind: 'Localizar',
      mkReplace: 'Substituir por',
      mkRegex: 'Expressão regular',
      mkIgnoreCase: 'Ignorar maiúsculas',
      mkAddPair: 'Adicionar um par',
      mkFrHint: 'Corpos comprimidos são descomprimidos e enviados sem compressão. Corpos acima de {n} e fluxos (gRPC, SSE) passam sem mudança. Numa expressão regular, $1 insere o primeiro grupo.',
      mkDelay: 'Atraso',
      mkDelayL: 'Atraso antes da resposta, segundos',
      mkDelayHint: 'De 0 a {n} s. Funciona com qualquer tipo de regra.',
      mkSave: 'Salvar',
      mkSaved: 'Salvo no celular.',
      mkRuleGone: 'Esta regra foi excluída no celular. Ao salvar, ela será criada de novo.',
      mkRevert: 'Desfazer mudanças',
      mkDelete: 'Apagar regra',
      mkDelTitle: 'Apagar a regra?',
      mkDelText: 'A regra "{n}" será removida do celular.',
      mkDelFile: 'O arquivo de corpo {f} também é apagado e não pode ser recuperado.',
      mkDiscardTitle: 'Descartar as mudanças?',
      mkDiscardText: 'A regra no editor tem mudanças não salvas.',
      mkDiscard: 'Descartar',
      mkReplaceTitle: 'Substituir todas as regras?',
      mkReplaceOk: 'Substituir',
      mkImported: 'Regras importadas: {n}.',
      mkMissing: 'Desligadas até que o arquivo de corpo seja escolhido de novo: {ids}.',
      mkImportBad: 'Não foi possível importar: {e}',
      mkErrRule: 'Regra #{n}: {e}',
      mkFromFlow: 'Criar um mock desta resposta',
      mkFromReq: 'Criar mock',
      mkFromFlowNo: 'Não foi possível criar o mock: {e}',
      tagMock: 'Mock',
      tagRewritten: 'Reescrita',
      tagMockTitle: 'Respondida pela regra de mock #{n}: o servidor não foi chamado',
      tagReqTitle: 'Requisição reescrita pela regra #{n}',
      tagRespTitle: 'Resposta reescrita pela regra #{n}',
      kMock: 'Mocks',
      tr_request: 'requisição reescrita (#{n})',
      tr_mock: 'respondida por um mock (#{n})',
      tr_response: 'resposta reescrita (#{n})',
      tr_body: 'corpo mudado',
      tr_delay: 'atraso de {d}',
      tr_skipped: 'regra #{n} ignorada: {r}',
      sk_body_too_large: 'o corpo passa do limite para mudanças',
      sk_body_slow: 'o corpo chegou devagar demais',
      sk_streaming: 'é um fluxo (gRPC, SSE)',
      sk_undecodable: 'não foi possível descomprimir o corpo',
      sk_file_missing: 'o arquivo de corpo sumiu',
      sk_bad_url: 'não foi possível montar a nova URL',
      sk_client_body: 'não foi possível ler o corpo do app',
      origReqMock: 'Requisição antes de a regra #{n} mudá-la',
      origRespMock: 'Resposta antes de a regra #{n} mudá-la',
      mkSameBody: 'sem mudança',
      mkBodyNotKept: 'mudado (o original não é guardado)',
      me_name: 'o nome passa de 200 caracteres',
      me_delay: 'o atraso deve ser de 0 a 60 s',
      me_status: 'o status deve ser um número de 200 a 599',
      me_notHeader: '{h} não é um cabeçalho',
      me_headerName: 'nome de cabeçalho inválido {h}',
      me_locked: '{h} não pode ser mudado: o HttpSapsan o define',
      me_headerValue: 'o valor do cabeçalho {h} tem quebra de linha ou um caractere não permitido',
      me_method: 'método inválido {m}',
      me_newPath: 'o novo caminho deve começar com / e não ter query, espaços, aspas, chaves, < > [ ] | \\ ^ ` nem caracteres de controle (codifique-os com %)',
      me_hostInvalid: 'não é um host: {h}. Digite um nome como api.example.com, sem https:// nem caminho; a porta depois de dois-pontos',
      me_pathStar: '"Começa com" compara o texto como está, incluindo *. Para uma máscara, escolha "Máscara com *"',
      me_replaceLong: 'um texto de busca ou de substituição passa de 64 KB',
      me_inlineTotal: 'os corpos de texto de todas as regras ocupam juntos mais de {n} MB: salve os grandes como arquivos',
      me_queryParam: 'um parâmetro de query tem caracteres de controle ou é longo demais',
      me_inline: 'um corpo de texto tem no máximo 1 MB: use um arquivo',
      me_noFile: 'nenhum arquivo de corpo escolhido',
      me_fileMissing: 'o arquivo de corpo sumiu: escolha de novo',
      me_fileBig: 'o arquivo de corpo é maior que 100 MB',
      me_frMock: 'um mock responde com o corpo inteiro: localizar e substituir é para reescritas',
      me_frPairs: 'localizar e substituir precisa de 1 a {n} pares',
      me_frEmpty: 'um campo "Localizar" está vazio',
      me_regex: 'expressão regular inválida: {e}',
      me_maxRules: 'no máximo {n} regras',
      me_notJson: 'não é um arquivo JSON',
      ff_noResp: 'a requisição não tem resposta',
      ff_active: 'a resposta ainda não terminou',
      ff_cut: 'o celular guardou só o começo do corpo, então não dá para copiá-lo inteiro',
      ff_undecodable: 'não foi possível descomprimir o corpo da resposta',
      requestsN: { one: '{n} requisição', other: '{n} requisições' },
      shownRequestsN: { one: '{n} requisição exibida', other: '{n} requisições exibidas' },
      navTraffic: 'Tráfego',
      navColls: 'Coleções',
      navDrafts: 'Rascunhos',
      segRequests: 'Requisições',
      tabParams: 'Parâmetros',
      keysSend: 'enviar',
      closeTab: 'Fechar aba',
      closeOthers: 'Fechar as outras abas',
      changedMark: 'Alterada',
      changedKept: 'Alterada, o original foi mantido',
      changedSaved: 'Alterada, não salva',
      revert: 'Restaurar',
      keptDraft: 'Mantida em Rascunhos',
      draftsHint: 'Aqui ficam as requisições que você escreve ou altera enquanto a aba do navegador estiver aberta.',
      respEmpty: 'A resposta aparece aqui depois que você enviar a requisição',
      layCol: 'Empilhado',
      layRow: 'Lado a lado',
      layNarrow: 'Espaço insuficiente: alargue a janela',
      modeEdit: 'Editar',
      modeView: 'Visualizar',
      addCookie: 'Adicionar cookie',
      heldNone: 'Nada está retido agora',
      heldOff: 'A interceptação está desativada',
      coNew: 'Nova coleção',
      coImport: 'Importar',
      coExport: 'Exportar para o Postman',
      coSearch: 'Pesquisar nas coleções',
      coEmpty: 'Ainda não há coleções',
      coEmptyHint: 'Salve requisições do tráfego ou solte aqui um arquivo de coleção do Postman. As coleções ficam no telefone.',
      coNewFolder: 'Nova pasta',
      coRename: 'Renomear',
      coVars: 'Variáveis',
      coVarsHint: 'Uma requisição pode usá-las como {{name}}.',
      coAddVar: 'Adicionar variável',
      coVarsPick: 'O que estiver marcado vira variáveis de “{name}”. Os valores já foram tirados das requisições.',
      coVarsNone: 'Sem variáveis',
      coVarInUrl: '{name} na URL',
      coVarUpdate: 'será atualizada',
      coVarsN: 'variáveis: {n}',
      coVarTaken: 'Esse nome já existe',
      coExportTitle: 'Exportar também os valores?',
      coExportText: 'As variáveis podem ter tokens e chaves. O que está escrito nas próprias requisições vai para o arquivo como está.',
      coExportWith: 'Com os valores',
      coCreate: 'Criar',
      coDelQ: 'Excluir “{c}”?',
      coDelColl: 'A coleção é excluída do telefone: {n}. Não é possível desfazer.',
      coDelItem: 'É excluído da coleção no telefone com todo o conteúdo. Não é possível desfazer.',
      coImported: '“{c}” importada: {n}',
      coFailed: 'O telefone recusou: {e}',
      coSaveTo: 'Salvar na coleção',
      coSaveTitle: 'Salvar na coleção',
      coReqName: 'Nome da requisição',
      coWhich: 'Coleção',
      coNewOpt: 'Nova coleção…',
      coAdded: 'Adicionado a “{c}”: {n}',
      coSame: 'já existiam: {n}',
      coNoBody: 'sem corpo completo: {n}',
      coNothing: 'Não há requisições HTTP para salvar aqui',
      coSaved: 'Salvo',
      coAuth: 'Autorização: {a}',
      coNoValue: 'Sem valor para: {v}. Defina nas variáveis da coleção.',
      coErrTooMany: 'Pode haver no máximo {n} coleções. Exclua uma primeiro.',
      coErrTooLarge: 'Uma coleção pode ter no máximo {n} MB.',
      coErrTooManyItems: 'Uma coleção pode ter no máximo {n} pastas e requisições.',
      coErrGone: 'A coleção não existe mais.',
      coErrItemGone: 'Este item não está mais na coleção.',
      coErrVarName: 'O nome não pode ter chaves',
      coErrFormat: 'Não é uma coleção do Postman no formato v2.1 ou v2.0.',
      coErrComplex: 'O arquivo da coleção está corrompido ou é complexo demais.',
      coErrStorage: 'Não foi possível gravar no armazenamento do celular. Verifique se há espaço livre.',
      coErrNotJson: 'Não é um arquivo de coleção (JSON esperado).',
      coVarDelText: 'Requisições que não serão enviadas sem ela: {n}',
      coChanged: 'Substituir a requisição no celular?',
      coChangedText: 'Ela foi alterada depois que esta aba a leu. Ao salvar, o que está nesta aba fica no lugar dela.',
      coFiles: 'Arquivos não ficam em uma coleção do Postman: escolha-os de novo antes de enviar.',
      navFinds: 'Falhas',
      navSteps: 'Passos',
      stepsEmptyText: 'No celular, ative as imagens da tela na Visão geral, toque em Iniciar e use o app. Cada passo mostra a tela e as requisições daquele momento.',
      stepsEmptyTitle: 'Nenhum passo ainda',
      stepN: 'Passo {n}',
      stepBefore: 'Antes',
      stepAfter: 'Depois',
      stepBackgroundN: 'Em segundo plano: {n}',
      pictureProtected: 'O app não permite gravar esta tela',
      pictureHidden: 'O app não estava na tela',
      pictureStopped: 'A gravação da tela já tinha terminado',
      pictureGone: 'Excluída para liberar espaço',
      stepOnScreen: 'O que havia na tela',
      stepsSelectedN: 'Selecionados: {n}',
      stepsSelectAll: 'Selecionar tudo',
      stepsDeleteTitle: { one: 'Excluir {n} passo?', other: 'Excluir {n} passos?' },
      stepsDeleteText: 'As imagens também são excluídas. As requisições continuam na lista.',
      report: 'Relatório',
      reportReview: 'Tudo o que aparece nestas imagens vai para o relatório. Cubra o que outras pessoas não devem ver ou retire a imagem.',
      reportHide: 'Ocultar tokens e senhas',
      reportHideOn: 'Nomes, endereços e outros dados pessoais das requisições ficam como estão.',
      reportHideOff: 'Quem abrir o relatório verá os tokens e as senhas e poderá entrar na conta.',
      reportBodies: 'Corpos das requisições e respostas',
      reportPaint: 'Cobrir',
      reportTakeOut: 'Retirar a imagem',
      reportPutBack: 'Colocar de volta',
      reportTakenOut: 'A imagem foi retirada',
      reportSave: 'Salvar',
      reportHidden: 'oculto',
      reportMessages: 'Mensagens',
      goBack: 'Anterior',
      goOn: 'Próximo',
      reportCut: 'Só o início é mostrado, {size} no total',
      reportNoteHidden: 'Tokens, senhas e cookies estão ocultos. O mesmo número indica o mesmo valor.',
      reportNoteTime: 'As imagens e as requisições são associadas só pelo horário: não é certo que tenha sido esta tela que as enviou.',
      choose: 'Escolher',
      undo: 'Desfazer',
      done: 'Concluído',
      reportPaintHint: 'Desenhe um retângulo sobre o que outras pessoas não devem ver.',
      reportTooBig: 'O relatório é grande demais. Escolha menos passos.',
      findingsOff: 'A busca de falhas está desativada nas configurações do app.',
      findings: 'Falhas de segurança',
      findingsNone: 'Nada encontrado',
      findingsNoneText: 'Os vazamentos e pontos fracos das requisições capturadas aparecerão aqui.',
      findingsSaveFalse: 'Salvar as falsas em um arquivo',
      findingsNoFalse: 'Nenhuma falha marcada como falsa ainda',
      findingsOpen: 'Abertas',
      findingsConfirmed: 'Confirmadas',
      findingsNoOpen: 'Nenhuma falha aberta',
      findingsNoOpenText: 'As novas aparecerão aqui.',
      findingsNoConfirmed: 'Nenhuma falha confirmada ainda',
      findingsNoConfirmedText: 'Abra uma falha e toque em “Confirmada” se o problema for real.',
      findingsNoFalseText: 'Abra uma falha e toque em “Falsa” se não houver problema.',
      findingCheck: 'verificar',
      findingConfirmed: 'Confirmada',
      findingFalse: 'Falsa',
      findingsFalse: 'Falsas',
      findingWhy: 'Por que isso importa',
      endpointsN: 'Endpoints ({n})',
      findingFix: 'Como corrigir',
      findingRequests: 'Requisições com esta falha',
      findingSave: 'Salvar',
      findingSaved: 'Salva',
      findingSavedText: 'Salva com a requisição. Ela continua em “Falhas salvas” mesmo que você exclua o tráfego.',
      findingsSaved: 'Falhas salvas',
      findingUnsaveTitle: 'Excluir a falha salva?',
      findingUnsaveText: 'As requisições salvas com ela também serão excluídas.',
      findingsSavedNone: 'Nenhuma falha salva',
      findingsSavedNoneText: 'Abra uma falha e toque em “Salvar”. Ela continua aqui mesmo sem a requisição, o host ou o app.',
      findingRequestHeader: 'Cabeçalho da requisição',
      findingResponseHeader: 'Cabeçalho da resposta',
      riskHigh: 'Alto',
      riskMedium: 'Médio',
      riskLow: 'Baixo',
      findingsHigh: 'Altas',
      findingsMedium: 'Médias',
      findingsLow: 'Baixas',
      bodyHint: 'Corpo da requisição',
      mockResponseBodyHint: 'Corpo da resposta',
      showValue: 'Mostrar o valor',
      hideValue: 'Ocultar o valor',
      fdSecretSent: 'O app envia uma chave secreta: {name}',
      fdSecretAnswer: 'Chave secreta em uma resposta: {name}',
      fdSecretWhy: 'Quem vê este tráfego pode pegar a chave e agir em nome do serviço: ler os dados ou gastar o dinheiro dele.',
      fdSecretFix: 'Revogue a chave, emita uma nova e guarde-a só no servidor.',
      fdTokenElsewhere: 'O token de {host} vai para outro site',
      fdTokenElsewhereWhy: 'Quem recebe o token pode entrar como o usuário.',
      fdTokenElsewhereFix: 'Envie o token só ao servidor que o emitiu.',
      fdPasswordUrl: 'Senha na URL',
      fdPasswordUrlWhy: 'As URLs ficam nos registros do servidor, e a senha fica com elas.',
      fdPasswordUrlFix: 'Envie a senha no corpo de uma requisição POST.',
      fdTokenUrl: 'Token de acesso na URL',
      fdTokenUrlWhy: 'As URLs ficam em registros e históricos. Quem as lê ali entra na conta.',
      fdTokenUrlFix: 'Envie o token no cabeçalho Authorization.',
      fdCleartextLogin: 'Login sem criptografia',
      fdCleartextLoginWhy: 'Qualquer pessoa no mesmo Wi-Fi vê a senha ou a sessão e pode entrar como o usuário.',
      fdCleartext: 'Requisições sem criptografia',
      fdCleartextWhy: 'Qualquer pessoa no mesmo Wi-Fi pode lê-las e alterá-las.',
      fdPersonalClear: 'Dados pessoais sem criptografia',
      fdPersonalClearWhy: 'Qualquer pessoa no mesmo Wi-Fi pode ler o telefone, o nome ou a data de nascimento do usuário.',
      fdCleartextFix: 'Mude para HTTPS e desative o HTTP simples no app.',
      fdJwtUnsigned: 'Token sem assinatura',
      fdJwtGuessable: 'Token com chave fácil de adivinhar: {key}',
      fdJwtForgeWhy: 'Qualquer pessoa pode criar um token assim para qualquer usuário e entrar com ele.',
      fdJwtForgeFix: 'Assine os tokens com uma chave longa e aleatória e recuse os que não têm assinatura.',
      fdJwtLong: { one: 'O token vale por {n} dia', other: 'O token vale por {n} dias' },
      fdJwtForever: 'O token nunca expira',
      fdJwtLongWhy: 'Um token roubado continua funcionando durante todo esse tempo.',
      fdJwtLongFix: 'Emita tokens de minutos ou horas e renove-os com um refresh token.',
      fdPasswordAnswer: 'Senha em uma resposta',
      fdPasswordAnswerWhy: 'O servidor nunca deve devolver uma senha, nem como hash: um hash pode ser quebrado.',
      fdPasswordAnswerFix: 'Remova este campo da resposta.',
      fdClientTrusted: 'O app define “{field}” sozinho',
      fdClientTrustedWhy: 'Se o servidor acreditar, qualquer pessoa pode colocar o próprio valor. Mude-o na requisição e veja o que o servidor faz.',
      fdClientTrustedFix: 'Calcule o valor no servidor e ignore o que chegou.',
      fdObjectId: 'Acesso por número: {name}',
      fdObjectIdWhy: 'Se o servidor não verificar o dono, outro número abre os dados de outra pessoa. Teste com duas contas suas.',
      fdObjectIdFix: 'Verifique no servidor se o registro pertence ao usuário.',
      fdSharedLogin: 'Um só login para todos: {login}',
      fdSharedLoginWhy: 'O app entra com a própria conta. Qualquer pessoa pode tirar essa senha do app e usar o servidor em nome dele.',
      fdSharedLoginFix: 'Remova a senha do app, troque-a no servidor e dê acesso separado a cada usuário.',
      fdUrlPhone: 'Número de telefone na URL',
      fdUrlEmail: 'E-mail na URL',
      fdUrlPersonWhy: 'As URLs ficam nos logs de servidores e proxies, e é fácil colocar outro número ou endereço. Verifique com duas contas suas o que o servidor responde.',
      fdUrlPersonFix: 'Envie no corpo da requisição e verifique no servidor quem está pedindo.',
      fdLookupPhone: 'Busca de pessoa por telefone',
      fdLookupEmail: 'Busca de pessoa por e-mail',
      fdLookupWhy: 'Se o servidor responde a qualquer número ou endereço, dá para coletar dados de outras pessoas por tentativa. Teste com duas contas suas.',
      fdLookupFix: 'Devolva só os dados do usuário que entrou.',
      fdServerError: 'O erro revela detalhes internos: {what}',
      fdServerErrorWhy: 'Mostra como o código e o banco de dados são feitos, o que facilita um ataque.',
      fdServerErrorFix: 'Responda com uma mensagem geral e deixe os detalhes no registro do servidor.',
      fdDatabase: 'Endereço do banco de dados com a senha',
      fdDatabaseWhy: 'Quem o vê pode entrar no banco de dados e ler ou mudar tudo, se ele estiver aberto à internet.',
      fdDatabaseFix: 'Troque a senha, guarde o endereço só no servidor e feche o banco de dados para conexões externas.',
      fdServerFile: 'O servidor entrega um arquivo próprio: {what}',
      fdServerFileWhy: 'Os arquivos do servidor não são para os usuários. Um deles costuma indicar que outros também podem ser lidos, inclusive com senhas.',
      fdServerFileFix: 'Não monte caminhos de arquivos com o que o app envia e verifique se o código é executado, e não enviado como texto.',
      fdJavaObject: 'O app envia um objeto Java',
      fdJavaObjectWhy: 'Se o servidor o abre sem verificar, um objeto alterado pode fazê-lo executar código de outra pessoa.',
      fdJavaObjectFix: 'Envie dados simples, como JSON. Se precisar de objetos Java, permita só classes conhecidas.',
      fdInternal: 'Endereço interno em uma resposta',
      fdInternalWhy: 'Mostra como é feita a rede por trás do servidor.',
      fdInternalFix: 'Forneça só endereços públicos.',
      fdVersion: 'O servidor informa a versão: {version}',
      fdVersionWhy: 'As falhas conhecidas dessa versão são fáceis de achar.',
      fdVersionFix: 'Oculte a versão nas configurações do servidor.',
      fdCard: 'Número completo do cartão em uma resposta',
      fdCardWhy: 'Quem recebe a resposta recebe o número do cartão.',
      fdCardFix: 'Envie só os quatro últimos dígitos.',
      fdTrackerEmail: 'O e-mail vai para a análise de dados',
      fdTrackerPhone: 'O número de telefone vai para a análise de dados',
      fdTrackerLocation: 'A localização vai para a análise de dados',
      fdTrackerIban: 'O número da conta bancária vai para a análise de dados',
      fdTrackerWhy: 'Outra empresa recebe dados pessoais do usuário, muitas vezes sem ele saber.',
      fdTrackerFix: 'Não envie ou use um identificador aleatório no lugar.',
      secRulesTitle: 'Regras de segurança',
      secRulesNone: 'Ainda sem regras',
      rulesBuiltin: 'Regras integradas',
      rulesBuiltinNote: 'O analisador funciona com estas regras. Não podem ser editadas, mas qualquer uma pode ser desativada ou servir de base para a sua.',
      ruleNotReported: 'Nível baixo: desativada até você ativar.',
      rulesSearchHint: 'Nome, id, padrão ou campo',
      ruleDeleted: 'Regra excluída',
      copyIt: 'Copiar',
      ruleMakeOwn: 'Criar a minha a partir dela',
      rulesNoneText: 'Adicione uma regra ou importe um conjunto compartilhado para verificar o tráfego com seus padrões.',
      ruleAdd: 'Adicionar regra',
      ruleTitleLabel: 'Título do achado',
      ruleLevel: 'Nível',
      rulePatternKind: 'Correspondência',
      ruleContains: 'Contém',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Ignorar maiúsculas',
      ruleWhere: 'Onde procurar',
      ruleWhereHint: 'Deixe vazio para procurar em tudo.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'Cabeçalhos da requisição',
      ruleWhereReqBody: 'Corpo da requisição',
      ruleWhereRespHeader: 'Cabeçalhos da resposta',
      ruleWhereRespBody: 'Corpo da resposta',
      ruleHost: 'Host (opcional)',
      ruleMethod: 'Método (opcional)',
      ruleWhyLabel: 'Por que importa (opcional)',
      ruleFixLabel: 'Como corrigir (opcional)',
      ruleDelete: 'Excluir',
      ruleNeedsPattern: 'Uma regra precisa de título e padrão',
      rulesMine: 'Minhas regras',
      rulesOnN: 'Ativas ({n})',
      rulesOffN: 'Inativas ({n})',
      rulesCount: '{on} de {n} ativas',
      rulesShown: '{n} de {all}',
      rulesMoreN: 'Mostrar mais ({n})',
      rulesSort: 'Ordenar',
      rulesSortId: 'Por número',
      rulesSortName: 'Por nome',
      rulesSortLevel: 'Nível alto primeiro',
      ruleBasedOn: 'Baseada em {id}',
      ruleBasedOnText: 'A verificação é a mesma da regra integrada, com as condições. O título, o nível, o host, o método e as listas abaixo são seus.',
      ruleWordsHint: 'Separadas por vírgulas. Vazio: como na regra integrada.',
      ruleNeedsTitle: 'Uma regra precisa de título',
      ruleBuiltinOn: '{id} continua ativa e vai encontrar o mesmo',
      ruleTurnOff: 'Desativar',
      rulesImport: 'Importar',
      rulesExport: 'Exportar',
      rulesBadFile: 'Esse arquivo não é uma lista de regras',
      rulesNoNew: 'Sem novas regras',
      rulesImported: { one: '{n} regra adicionada', other: '{n} regras adicionadas' },
      allHostsN: 'Todos ({n})',
      noMatches: 'Nenhum resultado',
      regexGroupUnclosed: 'O parêntese ( não está fechado',
      regexGroupUnopened: 'Um parêntese ) a mais',
      regexClassUnclosed: 'O colchete [ não está fechado',
      regexNothingToRepeat: 'Não há nada antes para repetir',
      regexLookAround: '(?=…), (?!…) e (?<=…) não são suportados',
      regexBackReference: 'Referências a grupos, como \\1, não são suportadas',
      regexEscape: 'Sequência desconhecida depois de \\',
      regexTooBig: 'O padrão é grande demais',
      regexBad: 'Erro na regex: {reason}',
      regexAt: '{what}, caractere {n}',
    },
    de: {
      loginTitle: 'Desktop-Modus',
      loginText: 'Geben Sie den 6-stelligen Code aus HttpSapsan auf dem Telefon ein (Einstellungen → Desktop-Modus).',
      codeLabel: 'Code',
      signIn: 'Anmelden',
      codeLen: 'Der Code hat 6 Ziffern.',
      wrongCode: 'Falscher Code. Verbleibende Versuche: {n}.',
      wrongCodeNoN: 'Falscher Code.',
      rotated: 'Der Code wurde nach zu vielen Fehlversuchen geändert. Lesen Sie den neuen Code auf dem Telefon ab.',
      sessionEnded: 'Die Sitzung ist beendet. Geben Sie den Code vom Telefon ein, um sich wieder anzumelden.',
      tooMany: 'Zu viele Versuche. Warten Sie eine Minute und versuchen Sie es erneut.',
      loginFailed: 'Anmeldung fehlgeschlagen (HTTP {n}).',
      noConn: 'Keine Verbindung zum Telefon',
      connecting: 'Verbindung wird hergestellt…',
      capturing: 'Mitschnitt läuft',
      stopped: 'Mitschnitt gestoppt',
      paused: 'Aktualisierung pausiert',
      liveTitle: 'Live: Die Liste wird aktualisiert, sobald Anfragen eintreffen',
      logout: 'Abmelden',
      exportBtn: 'Exportieren',
      exportHar: 'HAR exportieren',
      harAll: 'Alle Anfragen ({n})',
      harFiltered: 'Gefiltert ({n})',
      harPreparing: 'HAR wird vorbereitet…',
      harFailed: 'HAR-Export fehlgeschlagen',
      postmanNode: 'Nach Postman exportieren…',
      postmanTitle: 'Nach Postman exportieren',
      postmanName: 'Name der Sammlung',
      postmanPerEp: 'Eine Anfrage pro Endpunkt',
      postmanPerEpHint: 'Endpunkte haben dieselbe Methode und denselben Pfad; der letzte Aufruf wird behalten, mit seiner Antwort als Beispiel.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'Alle Anfragen',
      postmanFilteredWhat: 'Gefilterte Anfragen',
      postmanPreparing: 'Postman-Sammlung wird vorbereitet…',
      postmanFailed: 'Postman-Export fehlgeschlagen',
      exportAction: 'Exportieren',
      cancel: 'Abbrechen',
      theme_phone: 'Design: wie auf dem Telefon',
      theme_auto: 'Design: System',
      theme_light: 'Design: hell',
      theme_dark: 'Design: dunkel',
      theme_warm: 'Design: dunkel, warm',
      theme_dracula: 'Design: Dracula',
      appearance: 'Darstellung: Design und Sprache',
      themeHead: 'Design',
      themePhone: 'Wie auf dem Telefon',
      themeAuto: 'System',
      themeLight: 'Hell',
      themeDark: 'Dunkel',
      themeWarm: 'Dunkel, warm',
      themeDracula: 'Dracula',
      langHead: 'Sprache',
      langAuto: 'Browsersprache',
      searchPh: 'Filter: Methode, Host, Pfad, Status, App…',
      app: 'App',
      noApp: 'Unbekannte App',
      sentApp: 'Von HttpSapsan gesendet',
      treeTitle: 'Apps',
      treeSearch: 'App, Host oder Endpunkt suchen',
      treeCollapse: 'Alle einklappen',
      treeExpandAll: 'Alle ausklappen',
      treeNothing: 'Nichts gefunden',
      treeWaiting: 'Apps erscheinen hier mit ihrem Traffic',
      treeFilter: 'Nur dies anzeigen',
      treeUnfilter: 'Alle anzeigen',
      treeExpand: 'Ausklappen',
      treeFold: 'Einklappen',
      copyName: 'Name kopieren',
      treeResize: 'Ziehen, um die Baumbreite zu ändern',
      moreActions: 'Weitere Aktionen',
      selectedN: '{n} ausgewählt',
      selectedWhat: 'Ausgewählte Anfragen',
      clearBtn: 'Alle Anfragen leeren',
      deleteShown: 'Angezeigte löschen ({n})',
      deleteShownQ: '{n} löschen?',
      clearTitle: 'Alle Anfragen leeren?',
      clearConfirm: 'Sie werden auch auf dem Telefon gelöscht. Angeheftete Anfragen bleiben.',
      clearAction: 'Leeren',
      cleared: 'Geleert',
      clearFailed: 'Leeren fehlgeschlagen (HTTP {n}).',
      deleteTitle: 'Anfragen löschen?',
      deleteConfirm: 'Hier und auf dem Telefon löschen: {n}.',
      deleteAction: 'Löschen',
      deleteOne: 'Löschen',
      deleteN: 'Löschen ({n})',
      deleted: 'Gelöscht',
      deletedN: 'Gelöscht: {n}',
      deleteFailed: 'Löschen fehlgeschlagen (HTTP {n}).',
      wrapTitle: 'Lange Zeilen umbrechen',
      indentN: 'Einzug {n}',
      indentTitle: 'JSON-Einzug: 2 oder 4 Leerzeichen',
      highlightAll: 'Alle hervorheben',
      graphqlQuery: 'GraphQL-Abfrage',
      onlyDecrypted: 'Nur entschlüsselte',
      errors: 'Fehler',
      reset: 'Zurücksetzen',
      resetFilters: 'Filter zurücksetzen',
      shownOf: '{a} von {b}',
      colApp: 'App',
      colMethod: 'Methode',
      colStatus: 'Status',
      colSize: 'Größe',
      pinned: 'Angeheftet',
      allRequests: 'Alle Anfragen',
      waiting: 'Warten auf Traffic…',
      waitingHint: 'Starten Sie den Mitschnitt in HttpSapsan auf dem Telefon: Anfragen erscheinen hier, sobald sie stattfinden.',
      noMatch: 'Nichts entspricht dem Filter',
      noMatchHint: 'Vom Filter ausgeblendete Anfragen: {n}.',
      newAbove: '↑ {n} neu',
      notDecrypted: 'Nicht entschlüsselt',
      metaOnly: 'Nur Metadaten',
      certRejectedPinned: 'Die App hat das HttpSapsan-Zertifikat{r} abgelehnt, obwohl es im Systemspeicher liegt: Sie nutzt wahrscheinlich Zertifikat-Pinning. Der Host läuft jetzt ohne Entschlüsselung durch, nur Metadaten.',
      handshakeDropped: 'Die App hat die Verbindung während des TLS-Handshakes{r} geschlossen, ohne das Zertifikat abzulehnen. Browser brechen solche Anfragen oft ab; tut die App das bei diesem Host weiterhin, läuft der Host ohne Entschlüsselung durch.',
      certRejected: 'Die App vertraut dem HttpSapsan-Zertifikat{r} im Nutzerspeicher nicht. Seit Android 7 vertrauen die meisten Apps nur Systemzertifikaten, sofern sie Nutzerzertifikate nicht zulassen; manche nutzen zusätzlich Pinning. Der Host läuft jetzt ohne Entschlüsselung durch, nur Metadaten.',
      certRejectedMissing: 'Die App hat das HttpSapsan-Zertifikat{r} abgelehnt: Es ist auf dem Telefon nicht installiert, daher vertraut ihm keine App. Installieren Sie es über HttpSapsan auf dem Telefon. Der Host läuft jetzt ohne Entschlüsselung durch, nur Metadaten.',
      errUnreachable: 'Server nicht erreichbar:{r}',
      errUpstream: 'Upstream:{r}',
      errTimeout: 'Zeitüberschreitung beim Verbinden',
      icClientGone: "Die App hat aufgehört zu warten, während die Anfrage angehalten war; sie wurde nicht gesendet",
      icRepeatAborted: "Von HttpSapsan abgebrochen: dieselbe Anfrage wurde gerade abgebrochen",
      icStoppedBefore: "Die Aufzeichnung wurde beendet, bevor die Anfrage angehalten werden konnte; sie wurde nicht gesendet",
      icAborted: "Vom Anhalten in HttpSapsan abgebrochen: die Anfrage wurde nicht gesendet",
      icStoppedHeld: "Die Aufzeichnung wurde beendet, während die Anfrage angehalten war; sie wurde nicht gesendet",
      unitB: 'B',
      unitKB: 'KB',
      unitMB: 'MB',
      unitMs: 'ms',
      unitS: 's',
      tcpConn: 'TCP-Verbindung',
      errShort: 'ERR',
      selectHint: 'Wählen Sie eine Anfrage, um ihre Details zu sehen',
      keysSelect: 'auswählen',
      keysOpen: 'öffnen',
      keysSearch: 'suchen',
      tabRequest: 'Anfrage',
      tabResponse: 'Antwort',
      tabFrames: 'Frames',
      copyUrl: 'URL kopieren',
      copyCurl: 'Als cURL kopieren',
      exportOne: 'HAR exportieren',
      close: 'Schließen',
      gone: 'Diese Anfrage existiert auf dem Telefon nicht mehr.',
      unavailable: 'Nicht verfügbar: HttpSapsan auf dem Telefon unterstützt das noch nicht. Aktualisieren Sie die App.',
      loadFailed: 'Laden fehlgeschlagen: {e}',
      loading: 'Wird geladen…',
      connection: 'Verbindung',
      noTls: 'ohne TLS',
      clientAddr: 'Client {a}',
      serverAddr: 'Server {a}',
      kTiming: 'Zeiten',
      timeSend: 'Senden',
      timeWait: 'Warten',
      timeReceive: 'Empfangen',
      connReused: 'Die Verbindung bestand bereits',
      started: 'Gestartet',
      duration: 'Dauer',
      sentBytes: 'Gesendet: {n} B',
      receivedBytes: 'Empfangen: {n} B',
      error: 'Fehler',
      pinnedYes: 'Angeheftet',
      st_active: 'Läuft',
      st_done: 'Fertig',
      st_error: 'Fehler',
      c1xx: 'Information',
      c2xx: 'Erfolg',
      c3xx: 'Umleitung',
      c4xx: 'Client-Fehler',
      c5xx: 'Server-Fehler',
      requestLine: 'Anfragezeile',
      query: 'Query-Parameter',
      headers: 'Header',
      cookies: 'Cookies',
      body: 'Body',
      noHeaders: 'Keine Header',
      noResponse: 'Noch keine Antwort',
      ndTunnel: 'Diese TLS-Verbindung lief ohne Entschlüsselung durch, daher sind Header und Body nicht sichtbar, nur Metadaten. Meist vertraut die App keinem Nutzerzertifikat; sie kann auch Zertifikat-Pinning nutzen, oder der Host steht auf der Ausnahmeliste.',
      ndTunnelPinned: 'Diese TLS-Verbindung lief ohne Entschlüsselung durch, daher sind Header und Body nicht sichtbar, nur Metadaten. Das Zertifikat liegt im Systemspeicher, also nutzt die App wahrscheinlich Zertifikat-Pinning, oder der Host steht auf der Ausnahmeliste.',
      ndTunnelMissing: 'Diese TLS-Verbindung lief ohne Entschlüsselung durch, daher sind Header und Body nicht sichtbar, nur Metadaten. Das HttpSapsan-Zertifikat ist auf dem Telefon nicht installiert, daher vertrauen Apps ihm nicht; der Host kann auch auf der Ausnahmeliste stehen.',
      ndTls: 'Die Verbindung wurde entschlüsselt, überträgt aber kein HTTP, daher gibt es keine Header.',
      ndTcp: 'Das ist eine einfache TCP-Verbindung, kein HTTP: Nur ihre Größe wird erfasst.',
      m_format: 'Formatiert',
      m_tree: 'Baum',
      m_text: 'Text',
      m_hex: 'Hex',
      m_image: 'Bild',
      m_proto: 'Protobuf',
      pbGuessed: 'Der Content-Type nennt kein Protobuf: Der Body wird als Protobuf gelesen, weil er sich so parsen lässt.',
      pbNoSchema: 'Ohne Schema: nur Feldnummern und Wire-Typen.',
      pbMessage: 'Nachricht {n}',
      pbFields: 'Felder: {n}',
      pbTrailers: 'Trailer',
      pbCompressed: 'komprimiert, Entpacken fehlgeschlagen',
      pbFlag: 'protobuf',
      growing: 'kommt noch',
      growingTitle: 'Die Antwort kommt noch: bisher {n}. Aktualisieren Sie, um den Rest zu sehen.',
      refreshBody: 'Aktualisieren',
      decoded: 'entpackt',
      truncated: 'gekürzt',
      decodedTitle: 'Gemäß Content-Encoding dekomprimiert',
      truncatedTitle: 'Das Telefon hat nur den Anfang dieses Bodys behalten',
      emptyBody: 'Leerer Body',
      searchBody: 'Im Body suchen',
      prevMatch: 'Vorheriger Treffer (Umschalt+Eingabe)',
      nextMatch: 'Nächster Treffer (Eingabe)',
      hitsMore: 'noch {n} nicht gezeigt',
      copyBody: 'Body kopieren',
      m_parts: 'Teile',
      saveBody: 'Body als Datei speichern',
      savePart: 'Diesen Teil speichern',
      saveTrunc: 'Nur der Anfang wurde gespeichert: Das Telefon hat nur einen Teil dieses Bodys behalten',
      noParts: 'Die Teile dieses Multipart-Bodys wurden nicht gefunden',
      moreBytes: '… {n} weitere Bytes',
      moreItems: '… {n} weitere',
      bigPlain: 'Der Body ist groß und wird daher ohne Hervorhebung angezeigt.',
      imageFailed: 'Bild kann nicht angezeigt werden',
      items: 'Elemente: {n}',
      keys: 'Schlüssel: {n}',
      frames: 'Frames: {n}',
      lastFrames: 'die letzten {n} werden angezeigt',
      noFrames: 'Noch keine Frames',
      copied: 'Kopiert',
      curlBodyFile: 'cURL kopiert. Speichern Sie den binären Body separat als body.bin',
      copyFailed: 'Kopieren fehlgeschlagen',
      curlNone: 'Kein cURL für diese Anfrage',
      newRequest: 'Neue Anfrage',
      paneDetails: 'Details',
      noDrafts: 'Keine Entwürfe',
      replay: 'Wiederholen',
      replayTitle: 'Diese Anfrage unverändert erneut senden',
      clone: 'Duplizieren',
      copyPrefix: 'Kopie',
      closeDraft: 'Entwurf schließen',
      tooManyDrafts: 'Löschen Sie zuerst nicht benötigte Anfragen unter „Entwürfe“ (höchstens 50).',
      methodLabel: 'Methode',
      customMethod: 'Andere…',
      methodPh: 'METHODE',
      send: 'Senden',
      sending: 'Wird gesendet…',
      sentAs: 'Gesendet, Anfrage #{n}',
      openSent: 'Öffnen',
      http1Only: 'Nur HTTP/1.1',
      http1Title: 'Dem Server kein HTTP/2 anbieten',
      addParam: 'Parameter hinzufügen',
      addHeader: 'Header hinzufügen',
      addField: 'Feld hinzufügen',
      hName: 'Name',
      hValue: 'Wert',
      hKey: 'Schlüssel',
      hOn: 'Diesen Header senden',
      remove: 'Entfernen',
      b_none: 'Keiner',
      b_text: 'Text',
      b_json: 'JSON',
      b_form: 'Formular',
      noBody: 'Die Anfrage hat keinen Body',
      formatJson: 'Formatieren',
      jsonError: 'Ungültiges JSON: {e}',
      jsonJump: ' (klicken, um dorthin zu springen)',
      noCt: 'Kein Content-Type-Header.',
      addCt: '{v} hinzufügen',
      binBody: 'Binärer Body, {n} Bytes (nicht bearbeitbar)',
      binSent: 'Er wird unverändert gesendet.',
      dropBody: 'Body entfernen',
      b_mp: 'Formular (multipart)',
      pickFile: 'Datei wählen',
      pickFileTitle: 'Eine Datei als Body senden; Sie können sie auch hierher ziehen',
      fileTooBig: 'Die Datei ist zu groß: Das Limit ist {n}.',
      fileReadErr: 'Die Datei konnte nicht gelesen werden.',
      fileBody: 'Datei {f}, {n} Bytes',
      asText: 'Als Text bearbeiten',
      addTextField: 'Textfeld hinzufügen',
      addFileField: 'Dateifeld hinzufügen',
      replaceFile: 'Ersetzen',
      noFileName: 'kein Dateiname',
      mpAuto: 'Der Content-Type-Header mit der Boundary wird automatisch gesetzt.',
      mpEmpty: 'Keine Felder. Fügen Sie ein Text- oder Dateifeld hinzu oder ziehen Sie Dateien hierher.',
      lostBody: 'Der Body ({n} Bytes) war zu groß, um ein Neuladen der Seite zu überstehen.',
      bodyTrunc: 'Das Telefon hat nur den Anfang des mitgeschnittenen Bodys behalten: Er wird gekürzt gesendet.',
      crlf: 'CRLF',
      crlfTitle: 'Zeilenumbrüche als \\r\\n senden (für multipart nötig)',
      hostDiff: 'Der Host-Header ({h}) weicht vom Host in der URL ({u}) ab.',
      clAuto: 'Content-Length setzt das Telefon anhand des Bodys.',
      hasCtrl: 'Enthält unsichtbare oder richtungsändernde Zeichen:',
      badMethod: 'Die Methode darf nur lateinische Buchstaben enthalten.',
      badUrl: 'Die URL muss mit http:// oder https:// beginnen und einen Host enthalten.',
      badUrlSpace: 'Die URL enthält ein Leerzeichen oder ein Steuerzeichen. Kodieren Sie es: Ein Leerzeichen ist %20.',
      badHost: 'Die Adresse ist ungültig: Prüfen Sie Host und Port.',
      varsNeedColl: 'Variablen in doppelten geschweiften Klammern wirken nur in Anfragen einer Sammlung.',
      hostH2: 'Über HTTP/2 nimmt das Telefon den Host aus der URL (:authority), daher wird dieser Host-Header nicht gesendet. Aktivieren Sie „Nur HTTP/1.1“, um ihn zu senden.',
      sendFailed: 'Senden fehlgeschlagen: {e}',
      sendBad: 'Das Telefon hat die Anfrage abgelehnt: Prüfen Sie Methode und URL.',
      sendTooBig: 'Die Anfrage ist zu groß (über 48 MB).',
      sendForbidden: 'Abgelehnt (HTTP 403): Öffnen Sie diese Seite unter der Adresse, die HttpSapsan anzeigt.',
      sendHttp: 'Senden fehlgeschlagen (HTTP {n}).',
      replaying: 'Wird gesendet…',
      sentChip: 'Gesendet',
      typeAll: 'Alle',
      ft_text: 'Text',
      ft_image: 'Bild',
      ft_media: 'Medien',
      ft_binary: 'Binär',
      colType: 'Typ',
      kServer: 'Server',
      tlsYes: 'ja',
      // Intercept (held requests).
      icInd: { one: 'Abfangen: {n} angehalten', other: 'Abfangen: {n} angehalten' },
      auto_forward: 'unverändert weiterleiten',
      auto_synthetic: 'mit 502 abweisen',
      auto_abort: 'Verbindung schließen',
      heldHead: 'Angehalten',
      heldHint: 'Klicken Sie auf eine Anfrage, um sie vor dem Senden zu ändern',
      notifyBtn: 'Benachrichtigungen',
      notifyTitle: 'Eine Systembenachrichtigung zeigen, wenn eine Anfrage angehalten wird, während dieser Tab im Hintergrund ist',
      notifyGranted: 'Benachrichtigungen sind an.',
      notifyDenied: 'Benachrichtigungen sind für diese Seite in den Browsereinstellungen blockiert.',
      rulesBtn: 'Regeln',
      rulesTitle: 'Abfangregeln (nur lesen: sie werden am Telefon geändert)',
      forwardAll: 'Alle weiterleiten',
      forwardAllTitle: 'Alle angehaltenen Anfragen unverändert senden',
      heldForward: 'Weiterleiten',
      heldDrop: 'Abweisen',
      heldForwardTitle: 'Unverändert weitersenden',
      heldDropTitle: 'Der App mit 502 Bad Gateway antworten; der Server bekommt nichts',
      heldOpenTitle: 'Im Editor öffnen, um sie zu ändern',
      secLeft: '{s} s',
      autoIn_forward: 'weiter in {s} s',
      autoIn_synthetic: 'abgewiesen in {s} s',
      autoIn_abort: 'geschlossen in {s} s',
      o_forwarded: 'weitergeleitet',
      o_modified: 'mit Änderungen weitergeleitet',
      o_synthetic: 'abgewiesen (Antwort {n})',
      o_aborted: 'Verbindung geschlossen',
      o_autoForwarded: 'vom Timer weitergeleitet',
      o_autoSynthetic: 'vom Timer abgewiesen (Antwort {n})',
      o_autoAborted: 'vom Timer geschlossen',
      o_clientGone: 'die App hat aufgehört zu warten',
      o_released: 'unverändert freigegeben',
      o_notHeld: 'nicht angehalten',
      o_repeatDropped: 'als Wiederholung abgewiesen',
      decidedPhone: 'Schon am Telefon entschieden: {o}.',
      decidedWeb: 'Schon in einem anderen Tab entschieden: {o}.',
      decidedSystem: 'Schon entschieden: {o}.',
      decidedReleased: 'Unverändert freigegeben: Abfangen wurde ausgeschaltet oder die Anfrage am Telefon gelöscht.',
      heldSentUnchanged: 'Unverändert weitergeleitet: Ihre Änderungen wurden nicht gesendet. Sie bleiben hier und lassen sich als Kopie senden.',
      clientGone: 'Die App wartet nicht mehr auf die Antwort, daher wurde die Anfrage nicht gesendet.',
      heldNoLonger: 'Die Anfrage ist nicht mehr angehalten.',
      notHeldBecause: 'nicht angehalten: {r}',
      nh_no_observer: 'niemand hat zugesehen',
      nh_queue_full: 'zu viele Anfragen gleichzeitig angehalten',
      nh_app_host_full: 'zu viele für diese App und diesen Host angehalten',
      nh_bytes_full: 'angehaltene Bodys haben den ganzen reservierten Speicher belegt',
      nh_body_too_large: 'der Body überschreitet das Limit',
      nh_body_unbounded: 'der Body hat kein bekanntes Ende',
      nh_body_slow: 'der Body kam zu langsam',
      nh_excluded: 'diese Art wird nicht abgefangen (gRPC, SSE, CONNECT)',
      by_phone: 'am Telefon',
      by_web: 'aus dem Web',
      by_timer: 'vom Timer',
      by_system: 'von HttpSapsan',
      heldFor: '{d} angehalten',
      notifHeld: 'Anfrage angehalten',
      rulesHead: 'Abfangregeln',
      rulesNone: 'Noch keine Regeln: nichts wird angehalten.',
      ruleUnknownApp: 'unbekannte App',
      ruleHold: 'Anhalten',
      ruleSkip: 'Auslassen',
      ruleAnyMethod: 'jede Methode',
      ruleAnyHost: 'jeder Host',
      ruleAnyApp: 'jede App',
      ruleHttpsOnly: 'nur HTTPS',
      ruleOff: 'aus',
      icTimer: 'Timer {s} s, dann: {a}',
      icQuic: 'QUIC ist gesperrt, solange Abfangen an ist; Apps weichen auf TCP aus.',
      icNoQuic: 'QUIC ist nicht gesperrt: Anfragen über HTTP/3 gehen ohne Anhalten durch.',
      icReadOnly: 'Regeln werden am Telefon geändert.',
      icSwitch: 'Abfangen',
      releasedN: 'Weitergeleitet: {n}',
      heldDone: 'Erledigt',
      heldInvalid: 'Das Telefon hat die Änderung abgelehnt: {e}',
      heldTab: 'Angehalten',
      heldHostFixed: 'Nur Pfad und Query lassen sich ändern: Schema, Host und Port bleiben, wie sie waren.',
      modForward: 'Ändern und weiterleiten',
      modForwardTitle: 'Mit den hier gemachten Änderungen weitersenden',
      drop502: 'Abweisen (502)',
      dropAbort: 'Verbindung schließen',
      extend15: '+15 s',
      extendTitle: '15 s länger anhalten. Apps mit OkHttp geben meist nach etwa 7 s Warten auf, egal was der Timer zeigt.',
      sendCopy: 'Kopie senden',
      sendCopyTitle: 'Sendet den jetzigen Inhalt des Editors als neue Anfrage vom Telefon',
      stHeld: 'Pause',
      openHeld: 'Im Editor öffnen',
      kIntercept: 'Abfangen',
      origRequest: 'Ursprüngliche Anfrage (vor der Änderung)',
      // Mocks and rewrites.
      mkBtn: 'Mocks',
      mkBtnTitle: 'Mocks und Umschreiben: anstelle des Servers antworten, Anfragen und Antworten ändern',
      mkTitle: 'Mocks und Umschreiben',
      mkInd: { one: 'Mocks: {n} Regel', other: 'Mocks: {n} Regeln' },
      mkIndTitle: 'Mock-Regeln sind an und ändern den Live-Verkehr. Klicken, um sie zu sehen.',
      mkChip: 'Mocks',
      mkEnabled: 'Mocks an',
      mkEnabledTitle: 'Der Schalter für alle Regeln. Anders als das Abfangen bleiben Mocks an, wenn die Aufzeichnung neu startet.',
      mkStateOn: 'aktiv',
      mkStateIdle: 'keine Regel an',
      mkStateOff: 'aus',
      mkNew: 'Neue Regel',
      mkNewRule: 'Neue Regel',
      mkUnsaved: 'nicht gespeichert',
      mkImport: 'Importieren',
      mkImportAdd: 'Importieren und zu den Regeln hinzufügen',
      mkImportReplace: 'Importieren und alle Regeln ersetzen',
      mkExport: 'Als JSON exportieren',
      mkEmpty: 'Noch keine Regeln. Legen Sie eine an, oder öffnen Sie eine Anfrage und wählen Sie in ihrem Menü „Mock aus dieser Antwort erstellen“.',
      mkNoSel: 'Wählen Sie links eine Regel',
      mkOrderHint: 'Die Reihenfolge zählt: Für jede Art von Änderung gilt die erste aktive Regel, die passt.',
      mkNotHere: 'Regeln wirken nie auf den Verkehr von HttpSapsan selbst, auf ausgenommene Hosts (nicht entschlüsselt), WebSocket-Handshakes und CONNECT. Solange Mocks an sind, ist QUIC gesperrt und Apps nutzen TCP.',
      mkRuleOn: 'Regel an',
      mkUp: 'Nach oben',
      mkDown: 'Nach unten',
      mkHitsTitle: 'Treffer: {n}. Zuletzt: {t}.',
      mkHitsNever: 'Hat noch nicht gegriffen.',
      mkShadowed: 'Ohne Wirkung: „{r}“ greift bei denselben Anfragen zuerst',
      mkShadowedMock: 'Ohne Wirkung: Der Mock „{r}“ beantwortet diese Anfragen',
      mkBypass: 'In einigen oder allen Apps laufen diese Hosts ohne Entschlüsselung durch (Ausnahme), dort wirkt die Regel nicht: {h}',
      mkName: 'Name',
      mkNamePh: 'Optional: steht in der Liste',
      mkAction: 'Was sie tut',
      act_mock: 'Antwort ersetzen',
      act_rewriteResponse: 'Antwort umschreiben',
      act_rewriteRequest: 'Anfrage umschreiben',
      actShort_mock: 'Mock',
      actShort_rewriteResponse: 'Antwort',
      actShort_rewriteRequest: 'Anfrage',
      actHint_mock: 'HttpSapsan antwortet selbst: Der Server wird nicht aufgerufen. Eine Abfangregel hält die Anfrage trotzdem zuerst an.',
      actHint_rewriteResponse: 'Die Anfrage geht an den Server; seine Antwort wird auf dem Rückweg geändert.',
      actHint_rewriteRequest: 'Die Anfrage wird geändert, bevor sie an den Server geht. Abfangen und die anderen Regeln sehen die geänderte Anfrage.',
      mkMatch: 'Welche Anfragen',
      mkHosts: 'Hosts',
      mkHostsPh: 'api.example.com, *.example.com (leer: jeder Host)',
      mkMethods: 'Methoden',
      mkMethodsPh: 'GET, POST (leer: jede)',
      mkPath: 'Pfad',
      mkPathPrefix: 'beginnt mit',
      mkPathGlob: 'Maske mit *',
      mkPathPh: '/v1/users (leer: jeder Pfad)',
      mkQuery: 'Query-Parameter',
      mkQueryName: 'Name',
      mkQueryValue: 'Wert (leer: beliebig, * erlaubt)',
      mkApps: 'Apps',
      mkAppsPh: 'Paketnamen (leer: jede App; ? für Verkehr ohne App)',
      mkAppsSeen: 'App aus der Aufzeichnung hinzufügen',
      mkAppsNone: 'Noch keine Apps in der Aufzeichnung.',
      mkResponse: 'Antwort',
      mkRequest: 'Anfrage',
      mkStatus: 'Status',
      mkStatusKeep: 'unverändert',
      mkStatusMockHint: 'Von 200 bis 599; leer bedeutet 200.',
      mkStatusHint: 'Von 200 bis 599; leer behält den Status des Servers.',
      mkHeadersHint: 'Content-Length setzt HttpSapsan. Content-Type wird aus dem Text oder der Datei erkannt, wenn er hier nicht gesetzt ist.',
      mkHeaderOps: 'Header-Änderungen',
      mkOp: 'Änderung',
      op_set: 'Setzen',
      op_add: 'Hinzufügen',
      op_remove: 'Entfernen',
      mkAddChange: 'Änderung hinzufügen',
      mkHeaderOpsHint: 'Setzen ersetzt alle Header mit diesem Namen, Hinzufügen fügt einen weiteren an, Entfernen löscht sie. Content-Length, Transfer-Encoding und Hop-by-Hop-Header setzt HttpSapsan.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding und Hop-by-Hop-Header lassen sich nicht ändern.',
      mkMethod: 'Methode',
      mkMethodKeep: 'unverändert',
      mkNewPath: 'Neuer Pfad',
      mkNewPathPh: '/v2/users (ohne Query; leer: unverändert)',
      mkQueryOps: 'Änderungen der Query-Parameter',
      mkAddParam: 'Parameter hinzufügen',
      bk_keep: 'Unverändert',
      bk_empty: 'Leer',
      bk_inline: 'Text',
      bk_file: 'Datei',
      bk_findReplace: 'Suchen und ersetzen',
      mkBodyEmpty: 'Die Antwort hat keinen Body.',
      mkBodyKeep: 'Der Body bleibt, wie er ist.',
      mkInlineSize: '{s} von {n}',
      mkInlineOver: 'Über {n}: als Datei speichern.',
      mkToFile: 'Als Datei speichern',
      mkInlineHint: 'Wird als UTF-8-Text gesendet. Für Binärdaten oder Bodys über 1 MB eine Datei nehmen.',
      mkWholeHint: 'Ersetzt den ganzen Body. Eine komprimierte Antwort geht unkomprimiert.',
      mkBinary: 'Binärer Body, {n}',
      mkReplaceText: 'Alle Regeln auf dem Telefon werden durch die aus der Datei ersetzt, und die Body-Dateien entfernter Regeln werden gelöscht.',
      mkBinToText: 'Durch Text ersetzen',
      mkPick: 'Datei wählen',
      mkPickOther: 'Andere Datei wählen',
      mkDrop: 'oder hier ablegen (bis {n})',
      mkUploading: 'Wird hochgeladen: {p} %',
      mkUploadFail: 'Datei konnte nicht hochgeladen werden: {e}',
      mkFileTooBig: 'Die Datei ist größer als {n}.',
      mkNoSpace: 'Body-Dateien belegen auf dem Telefon schon {n}: löschen Sie zuerst einige Regeln.',
      mkFileHint: 'Wird beim Lesen aus dem Speicher des Telefons gesendet, nie ganz geladen. Content-Type und Content-Length kommen aus der Datei, wenn sie oben nicht gesetzt sind.',
      mkUseFileType: 'Typ der Datei verwenden: {type}',
      mkFileReqHint: 'Wird aus dem Speicher des Telefons anstelle des Anfrage-Bodys gesendet.',
      mkFind: 'Suchen',
      mkReplace: 'Ersetzen durch',
      mkRegex: 'Regulärer Ausdruck',
      mkIgnoreCase: 'Groß-/Kleinschreibung ignorieren',
      mkAddPair: 'Paar hinzufügen',
      mkFrHint: 'Komprimierte Bodys werden entpackt und unkomprimiert gesendet. Bodys über {n} und Streams (gRPC, SSE) gehen unverändert durch. In einem regulären Ausdruck fügt $1 die erste Gruppe ein.',
      mkDelay: 'Verzögerung',
      mkDelayL: 'Verzögerung vor der Antwort, Sekunden',
      mkDelayHint: 'Von 0 bis {n} s. Wirkt bei jeder Art von Regel.',
      mkSave: 'Speichern',
      mkSaved: 'Auf dem Telefon gespeichert.',
      mkRuleGone: 'Diese Regel wurde auf dem Telefon gelöscht. Beim Speichern wird sie neu angelegt.',
      mkRevert: 'Änderungen verwerfen',
      mkDelete: 'Regel löschen',
      mkDelTitle: 'Regel löschen?',
      mkDelText: 'Die Regel „{n}“ wird vom Telefon entfernt.',
      mkDelFile: 'Ihre Body-Datei {f} wird ebenfalls gelöscht; das lässt sich nicht rückgängig machen.',
      mkDiscardTitle: 'Änderungen verwerfen?',
      mkDiscardText: 'Die Regel im Editor hat ungespeicherte Änderungen.',
      mkDiscard: 'Verwerfen',
      mkReplaceTitle: 'Alle Regeln ersetzen?',
      mkReplaceOk: 'Ersetzen',
      mkImported: 'Importierte Regeln: {n}.',
      mkMissing: 'Aus, bis ihre Body-Datei erneut gewählt wird: {ids}.',
      mkImportBad: 'Import fehlgeschlagen: {e}',
      mkErrRule: 'Regel #{n}: {e}',
      mkFromFlow: 'Mock aus dieser Antwort erstellen',
      mkFromReq: 'Mock erstellen',
      mkFromFlowNo: 'Mock kann nicht erstellt werden: {e}',
      tagMock: 'Mock',
      tagRewritten: 'Umgeschrieben',
      tagMockTitle: 'Von Mock-Regel #{n} beantwortet: der Server wurde nicht aufgerufen',
      tagReqTitle: 'Anfrage von Regel #{n} umgeschrieben',
      tagRespTitle: 'Antwort von Regel #{n} umgeschrieben',
      kMock: 'Mocks',
      tr_request: 'Anfrage umgeschrieben (#{n})',
      tr_mock: 'von einem Mock beantwortet (#{n})',
      tr_response: 'Antwort umgeschrieben (#{n})',
      tr_body: 'Body geändert',
      tr_delay: 'um {d} verzögert',
      tr_skipped: 'Regel #{n} übersprungen: {r}',
      sk_body_too_large: 'der Body ist über dem Limit für Änderungen',
      sk_body_slow: 'der Body kam zu langsam',
      sk_streaming: 'ein Stream (gRPC, SSE)',
      sk_undecodable: 'der Body ließ sich nicht entpacken',
      sk_file_missing: 'die Body-Datei fehlt',
      sk_bad_url: 'die neue URL ließ sich nicht bilden',
      sk_client_body: 'der Body der App ließ sich nicht lesen',
      origReqMock: 'Anfrage, bevor Regel #{n} sie änderte',
      origRespMock: 'Antwort, bevor Regel #{n} sie änderte',
      mkSameBody: 'unverändert',
      mkBodyNotKept: 'geändert (das Original wird nicht aufbewahrt)',
      me_name: 'der Name ist länger als 200 Zeichen',
      me_delay: 'die Verzögerung muss zwischen 0 und 60 s liegen',
      me_status: 'der Status muss eine Zahl von 200 bis 599 sein',
      me_notHeader: '{h} ist kein Header',
      me_headerName: 'ungültiger Header-Name {h}',
      me_locked: '{h} lässt sich nicht ändern: HttpSapsan setzt ihn',
      me_headerValue: 'der Wert des Headers {h} enthält einen Zeilenumbruch oder ein unzulässiges Zeichen',
      me_method: 'ungültige Methode {m}',
      me_newPath: 'der neue Pfad muss mit / beginnen und darf keine Query, Leerzeichen, Anführungszeichen, geschweiften Klammern, < > [ ] | \\ ^ ` oder Steuerzeichen enthalten (mit % kodieren)',
      me_hostInvalid: 'kein Host: {h}. Geben Sie einen Namen wie api.example.com ein, ohne https:// und Pfad; einen Port nach einem Doppelpunkt',
      me_pathStar: '„Beginnt mit“ vergleicht den Text wörtlich, samt *. Für eine Maske wählen Sie „Maske mit *“',
      me_replaceLong: 'ein Such- oder Ersetzungstext ist länger als 64 KB',
      me_inlineTotal: 'die Text-Bodys aller Regeln belegen zusammen mehr als {n} MB: speichern Sie große als Dateien',
      me_queryParam: 'ein Query-Parameter enthält Steuerzeichen oder ist zu lang',
      me_inline: 'ein Text-Body hat höchstens 1 MB: nehmen Sie eine Datei',
      me_noFile: 'keine Body-Datei gewählt',
      me_fileMissing: 'die Body-Datei fehlt: wählen Sie sie erneut',
      me_fileBig: 'die Body-Datei ist größer als 100 MB',
      me_frMock: 'ein Mock antwortet mit einem ganzen Body: Suchen und Ersetzen ist für das Umschreiben',
      me_frPairs: 'Suchen und Ersetzen braucht 1 bis {n} Paare',
      me_frEmpty: 'ein Feld „Suchen“ ist leer',
      me_regex: 'ungültiger regulärer Ausdruck: {e}',
      me_maxRules: 'höchstens {n} Regeln',
      me_notJson: 'keine JSON-Datei',
      ff_noResp: 'die Anfrage hat keine Antwort',
      ff_active: 'die Antwort ist noch nicht fertig',
      ff_cut: 'das Telefon hat nur den Anfang des Bodys behalten, daher lässt er sich nicht ganz kopieren',
      ff_undecodable: 'der Body der Antwort ließ sich nicht entpacken',
      requestsN: { one: '{n} Anfrage', other: '{n} Anfragen' },
      shownRequestsN: { one: '{n} angezeigte Anfrage', other: '{n} angezeigte Anfragen' },
      navTraffic: 'Traffic',
      navColls: 'Sammlungen',
      navDrafts: 'Entwürfe',
      segRequests: 'Anfragen',
      tabParams: 'Parameter',
      keysSend: 'senden',
      closeTab: 'Tab schließen',
      closeOthers: 'Andere Tabs schließen',
      changedMark: 'Geändert',
      changedKept: 'Geändert, das Original bleibt erhalten',
      changedSaved: 'Geändert, nicht gespeichert',
      revert: 'Zurücksetzen',
      keptDraft: 'In den Entwürfen behalten',
      draftsHint: 'Hier bleiben Anfragen, die Sie schreiben oder ändern, solange der Browser-Tab offen ist.',
      respEmpty: 'Die Antwort erscheint hier, sobald Sie die Anfrage senden',
      layCol: 'Untereinander',
      layRow: 'Nebeneinander',
      layNarrow: 'Nicht genug Platz: Verbreitern Sie das Fenster',
      modeEdit: 'Bearbeiten',
      modeView: 'Ansicht',
      addCookie: 'Cookie hinzufügen',
      heldNone: 'Gerade wird nichts angehalten',
      heldOff: 'Anhalten ist ausgeschaltet',
      coNew: 'Neue Sammlung',
      coImport: 'Importieren',
      coExport: 'Für Postman exportieren',
      coSearch: 'Sammlungen durchsuchen',
      coEmpty: 'Noch keine Sammlungen',
      coEmptyHint: 'Speichern Sie Anfragen aus dem Traffic oder ziehen Sie eine Postman-Sammlung hierher. Die Sammlungen liegen auf dem Telefon.',
      coNewFolder: 'Neuer Ordner',
      coRename: 'Umbenennen',
      coVars: 'Variablen',
      coVarsHint: 'Eine Anfrage kann sie als {{name}} verwenden.',
      coAddVar: 'Variable hinzufügen',
      coVarsPick: 'Das Markierte wird zu Variablen von „{name}“. Die Werte stammen bereits aus den Anfragen.',
      coVarsNone: 'Ohne Variablen',
      coVarInUrl: '{name} in der URL',
      coVarUpdate: 'wird aktualisiert',
      coVarsN: 'Variablen: {n}',
      coVarTaken: 'Diesen Namen gibt es schon',
      coExportTitle: 'Auch die Werte exportieren?',
      coExportText: 'Variablen können Token und Schlüssel enthalten. Was in den Anfragen selbst steht, kommt unverändert in die Datei.',
      coExportWith: 'Mit Werten',
      coCreate: 'Erstellen',
      coDelQ: '„{c}“ löschen?',
      coDelColl: 'Die Sammlung wird vom Telefon gelöscht: {n}. Das lässt sich nicht rückgängig machen.',
      coDelItem: 'Wird mitsamt Inhalt aus der Sammlung auf dem Telefon gelöscht. Das lässt sich nicht rückgängig machen.',
      coImported: '„{c}“ importiert: {n}',
      coFailed: 'Das Telefon hat abgelehnt: {e}',
      coSaveTo: 'In Sammlung speichern',
      coSaveTitle: 'In Sammlung speichern',
      coReqName: 'Name der Anfrage',
      coWhich: 'Sammlung',
      coNewOpt: 'Neue Sammlung…',
      coAdded: 'Zu „{c}“ hinzugefügt: {n}',
      coSame: 'schon vorhanden: {n}',
      coNoBody: 'ohne vollständigen Body: {n}',
      coNothing: 'Hier gibt es keine HTTP-Anfrage zum Speichern',
      coSaved: 'Gespeichert',
      coAuth: 'Autorisierung: {a}',
      coNoValue: 'Kein Wert für: {v}. Legen Sie ihn in den Variablen der Sammlung fest.',
      coErrTooMany: 'Es sind höchstens {n} Sammlungen möglich. Löschen Sie zuerst eine.',
      coErrTooLarge: 'Eine Sammlung darf höchstens {n} MB groß sein.',
      coErrTooManyItems: 'Eine Sammlung kann höchstens {n} Ordner und Anfragen enthalten.',
      coErrGone: 'Die Sammlung ist nicht mehr da.',
      coErrItemGone: 'Dieser Eintrag ist nicht mehr in der Sammlung.',
      coErrVarName: 'Der Name darf keine geschweiften Klammern haben',
      coErrFormat: 'Keine Postman-Sammlung im Format v2.1 oder v2.0.',
      coErrComplex: 'Die Sammlungsdatei ist beschädigt oder zu komplex.',
      coErrStorage: 'Der Speicher des Telefons ließ sich nicht beschreiben. Prüfen Sie, ob genug Platz frei ist.',
      coErrNotJson: 'Keine Sammlungsdatei (JSON erwartet).',
      coVarDelText: 'Anfragen, die ohne sie nicht gesendet werden: {n}',
      coChanged: 'Anfrage auf dem Telefon ersetzen?',
      coChangedText: 'Sie wurde geändert, nachdem dieser Tab sie gelesen hat. Beim Speichern tritt der Inhalt dieses Tabs an ihre Stelle.',
      coFiles: 'Dateien werden in einer Postman-Sammlung nicht gespeichert: Wählen Sie sie vor dem Senden neu aus.',
      navFinds: 'Befunde',
      navSteps: 'Schritte',
      stepsEmptyText: 'Schalten Sie auf dem Telefon in der Übersicht die Bildschirmfotos ein, tippen Sie auf „Starten“ und benutzen Sie die App. Jeder Schritt zeigt den Bildschirm und die Anfragen dieses Moments.',
      stepsEmptyTitle: 'Noch keine Schritte',
      stepN: 'Schritt {n}',
      stepBefore: 'Vorher',
      stepAfter: 'Nachher',
      stepBackgroundN: 'Im Hintergrund: {n}',
      pictureProtected: 'Die App lässt nicht zu, dass dieser Bildschirm aufgenommen wird',
      pictureHidden: 'Die App war nicht auf dem Bildschirm',
      pictureStopped: 'Die Aufnahme war bereits beendet',
      pictureGone: 'Gelöscht, um Speicherplatz freizugeben',
      stepOnScreen: 'Was auf dem Bildschirm war',
      stepsSelectedN: 'Ausgewählt: {n}',
      stepsSelectAll: 'Alle auswählen',
      stepsDeleteTitle: { one: '{n} Schritt löschen?', other: '{n} Schritte löschen?' },
      stepsDeleteText: 'Die Bilder werden mitgelöscht. Die Anfragen bleiben in der Liste.',
      report: 'Bericht',
      reportReview: 'Alles auf diesen Bildern kommt in den Bericht. Übermalen Sie, was andere nicht sehen sollen, oder entfernen Sie das Bild.',
      reportHide: 'Tokens und Passwörter verbergen',
      reportHideOn: 'Namen, Adressen und andere persönliche Daten in den Anfragen bleiben, wie sie sind.',
      reportHideOff: 'Wer den Bericht öffnet, sieht die Tokens und Passwörter und kann damit womöglich in das Konto gelangen.',
      reportBodies: 'Bodys der Anfragen und Antworten',
      reportPaint: 'Übermalen',
      reportTakeOut: 'Bild entfernen',
      reportPutBack: 'Zurückholen',
      reportTakenOut: 'Das Bild wurde entfernt',
      reportSave: 'Speichern',
      reportHidden: 'verborgen',
      reportMessages: 'Nachrichten',
      goBack: 'Zurück',
      goOn: 'Weiter',
      reportCut: 'Nur der Anfang wird gezeigt, insgesamt {size}',
      reportNoteHidden: 'Tokens, Passwörter und Cookies sind verborgen. Dieselbe Nummer steht für denselben Wert.',
      reportNoteTime: 'Bilder und Anfragen sind nur über die Zeit zugeordnet: Es ist nicht sicher, dass genau dieser Bildschirm sie gesendet hat.',
      choose: 'Auswählen',
      undo: 'Rückgängig',
      done: 'Fertig',
      reportPaintHint: 'Ziehen Sie ein Rechteck über das, was andere nicht sehen sollen.',
      reportTooBig: 'Der Bericht ist zu groß. Wählen Sie weniger Schritte aus.',
      findingsOff: 'Die Suche nach Befunden ist in den Einstellungen der App ausgeschaltet.',
      findings: 'Sicherheitsbefunde',
      findingsNone: 'Nichts gefunden',
      findingsNoneText: 'Hier erscheinen Lecks und Schwachstellen aus den aufgezeichneten Anfragen.',
      findingsSaveFalse: 'Falsche in Datei speichern',
      findingsNoFalse: 'Noch kein Befund ist als falsch markiert',
      findingsOpen: 'Offen',
      findingsConfirmed: 'Bestätigt',
      findingsNoOpen: 'Keine offenen Befunde',
      findingsNoOpenText: 'Neue erscheinen hier.',
      findingsNoConfirmed: 'Noch keine bestätigten Befunde',
      findingsNoConfirmedText: 'Öffnen Sie einen Befund und tippen Sie auf „Bestätigt“, wenn das Problem echt ist.',
      findingsNoFalseText: 'Öffnen Sie einen Befund und tippen Sie auf „Falsch“, wenn es kein Problem gibt.',
      findingCheck: 'prüfen',
      findingConfirmed: 'Bestätigt',
      findingFalse: 'Falsch',
      findingsFalse: 'Falsch',
      findingWhy: 'Warum das wichtig ist',
      endpointsN: 'Endpunkte ({n})',
      findingFix: 'So beheben',
      findingRequests: 'Anfragen mit diesem Befund',
      findingSave: 'Speichern',
      findingSaved: 'Gespeichert',
      findingSavedText: 'Mit der Anfrage gespeichert. Der Befund bleibt unter „Gespeicherte Befunde“, auch wenn Sie den Datenverkehr löschen.',
      findingsSaved: 'Gespeicherte Befunde',
      findingUnsaveTitle: 'Gespeicherten Befund löschen?',
      findingUnsaveText: 'Die damit gespeicherten Anfragen werden auch gelöscht.',
      findingsSavedNone: 'Keine gespeicherten Befunde',
      findingsSavedNoneText: 'Öffnen Sie einen Befund und tippen Sie auf „Speichern“. Er bleibt hier, auch wenn Anfrage, Host oder App nicht mehr da sind.',
      findingRequestHeader: 'Anfrage-Header',
      findingResponseHeader: 'Antwort-Header',
      riskHigh: 'Hoch',
      riskMedium: 'Mittel',
      riskLow: 'Niedrig',
      findingsHigh: 'Hoch',
      findingsMedium: 'Mittel',
      findingsLow: 'Niedrig',
      bodyHint: 'Anfrage-Body',
      mockResponseBodyHint: 'Antwort-Body',
      showValue: 'Wert anzeigen',
      hideValue: 'Wert ausblenden',
      fdSecretSent: 'Die App sendet einen geheimen Schlüssel: {name}',
      fdSecretAnswer: 'Geheimer Schlüssel in einer Antwort: {name}',
      fdSecretWhy: 'Wer diesen Datenverkehr sieht, kann den Schlüssel nehmen und im Namen des Dienstes handeln: Daten lesen oder Geld ausgeben.',
      fdSecretFix: 'Schlüssel widerrufen, einen neuen ausstellen und nur auf dem Server aufbewahren.',
      fdTokenElsewhere: 'Das Token von {host} geht an eine andere Seite',
      fdTokenElsewhereWhy: 'Wer das Token erhält, kann sich als der Nutzer anmelden.',
      fdTokenElsewhereFix: 'Das Token nur an den Server senden, der es ausgestellt hat.',
      fdPasswordUrl: 'Passwort in der URL',
      fdPasswordUrlWhy: 'URLs bleiben in Serverprotokollen, und mit ihnen das Passwort.',
      fdPasswordUrlFix: 'Das Passwort im Body einer POST-Anfrage senden.',
      fdTokenUrl: 'Zugriffstoken in der URL',
      fdTokenUrlWhy: 'URLs bleiben in Protokollen und im Verlauf. Wer sie dort liest, kommt ins Konto.',
      fdTokenUrlFix: 'Das Token im Header Authorization senden.',
      fdCleartextLogin: 'Anmeldung ohne Verschlüsselung',
      fdCleartextLoginWhy: 'Jeder im selben WLAN sieht das Passwort oder die Sitzung und kann sich als der Nutzer anmelden.',
      fdCleartext: 'Anfragen ohne Verschlüsselung',
      fdCleartextWhy: 'Jeder im selben WLAN kann sie lesen und ändern.',
      fdPersonalClear: 'Persönliche Daten ohne Verschlüsselung',
      fdPersonalClearWhy: 'Jeder im selben WLAN kann Telefonnummer, Namen oder Geburtsdatum des Nutzers lesen.',
      fdCleartextFix: 'Auf HTTPS umstellen und einfaches HTTP in der App abschalten.',
      fdJwtUnsigned: 'Token ohne Signatur',
      fdJwtGuessable: 'Token mit erratbarem Schlüssel: {key}',
      fdJwtForgeWhy: 'Jeder kann so ein Token für jeden Nutzer erstellen und sich damit anmelden.',
      fdJwtForgeFix: 'Tokens mit einem langen Zufallsschlüssel signieren und unsignierte ablehnen.',
      fdJwtLong: { one: 'Das Token gilt {n} Tag', other: 'Das Token gilt {n} Tage' },
      fdJwtForever: 'Das Token läuft nie ab',
      fdJwtLongWhy: 'Ein gestohlenes Token funktioniert die ganze Zeit weiter.',
      fdJwtLongFix: 'Tokens für Minuten oder Stunden ausstellen und mit einem Refresh-Token erneuern.',
      fdPasswordAnswer: 'Passwort in einer Antwort',
      fdPasswordAnswerWhy: 'Der Server sollte ein Passwort nie zurückgeben, auch nicht als Hash: Ein Hash lässt sich knacken.',
      fdPasswordAnswerFix: 'Dieses Feld aus der Antwort entfernen.',
      fdClientTrusted: 'Die App setzt „{field}“ selbst',
      fdClientTrustedWhy: 'Wenn der Server das glaubt, kann jeder einen eigenen Wert einsetzen. Ändern Sie ihn in der Anfrage und sehen Sie, was der Server tut.',
      fdClientTrustedFix: 'Den Wert auf dem Server berechnen und den gesendeten ignorieren.',
      fdObjectId: 'Zugriff über Nummer: {name}',
      fdObjectIdWhy: 'Prüft der Server den Besitzer nicht, öffnet eine andere Nummer fremde Daten. Testen Sie es mit zwei eigenen Konten.',
      fdObjectIdFix: 'Auf dem Server prüfen, dass der Eintrag dem Nutzer gehört.',
      fdSharedLogin: 'Ein Login für alle: {login}',
      fdSharedLoginWhy: 'Die App meldet sich mit eigenem Konto an. Jeder kann dieses Passwort aus der App holen und den Server in ihrem Namen nutzen.',
      fdSharedLoginFix: 'Passwort aus der App entfernen, auf dem Server ändern und jedem Nutzer eigenen Zugang geben.',
      fdUrlPhone: 'Telefonnummer in der URL',
      fdUrlEmail: 'E-Mail-Adresse in der URL',
      fdUrlPersonWhy: 'URLs bleiben in den Logs von Servern und Proxys, und eine andere Nummer oder Adresse ist schnell eingesetzt. Prüfen Sie mit zwei eigenen Konten, was der Server antwortet.',
      fdUrlPersonFix: 'Im Body der Anfrage senden und auf dem Server prüfen, wer fragt.',
      fdLookupPhone: 'Personensuche per Telefonnummer',
      fdLookupEmail: 'Personensuche per E-Mail',
      fdLookupWhy: 'Antwortet der Server auf jede Nummer oder Adresse, lassen sich fremde Daten durch Ausprobieren sammeln. Testen Sie es mit zwei eigenen Konten.',
      fdLookupFix: 'Nur Daten des angemeldeten Nutzers zurückgeben.',
      fdServerError: 'Der Fehler verrät interne Details: {what}',
      fdServerErrorWhy: 'Er zeigt, wie Code und Datenbank aufgebaut sind. Das erleichtert Angriffe.',
      fdServerErrorFix: 'Allgemein antworten und die Details im Serverprotokoll lassen.',
      fdDatabase: 'Datenbankadresse mit Passwort',
      fdDatabaseWhy: 'Wer sie sieht, kann sich bei der Datenbank anmelden und alles lesen oder ändern, falls sie aus dem Internet erreichbar ist.',
      fdDatabaseFix: 'Passwort ändern, die Adresse nur auf dem Server aufbewahren und die Datenbank für Verbindungen von außen sperren.',
      fdServerFile: 'Der Server gibt eine eigene Datei heraus: {what}',
      fdServerFileWhy: 'Dateien des Servers sind nicht für Nutzer gedacht. Oft lassen sich dann auch andere lesen, auch solche mit Passwörtern.',
      fdServerFileFix: 'Dateipfade nicht aus Angaben der App bilden und prüfen, dass Code ausgeführt und nicht als Text gesendet wird.',
      fdJavaObject: 'Die App sendet ein Java-Objekt',
      fdJavaObjectWhy: 'Entpackt der Server es ungeprüft, kann ein verändertes Objekt ihn fremden Code ausführen lassen.',
      fdJavaObjectFix: 'Einfache Daten wie JSON senden. Sind Java-Objekte nötig, nur bekannte Klassen erlauben.',
      fdInternal: 'Interne Adresse in einer Antwort',
      fdInternalWhy: 'Sie zeigt, wie das Netz hinter dem Server aufgebaut ist.',
      fdInternalFix: 'Nur öffentliche Adressen herausgeben.',
      fdVersion: 'Der Server nennt seine Version: {version}',
      fdVersionWhy: 'Bekannte Lücken dieser Version sind leicht zu finden.',
      fdVersionFix: 'Die Version in den Servereinstellungen verbergen.',
      fdCard: 'Volle Kartennummer in einer Antwort',
      fdCardWhy: 'Wer die Antwort bekommt, bekommt die Kartennummer.',
      fdCardFix: 'Nur die letzten vier Ziffern senden.',
      fdTrackerEmail: 'E-Mail-Adresse geht an Analysedienst',
      fdTrackerPhone: 'Telefonnummer geht an Analysedienst',
      fdTrackerLocation: 'Standort geht an Analysedienst',
      fdTrackerIban: 'Bankkontonummer geht an Analysedienst',
      fdTrackerWhy: 'Eine andere Firma erhält persönliche Daten des Nutzers, oft ohne sein Wissen.',
      fdTrackerFix: 'Weglassen oder stattdessen eine zufällige Kennung senden.',
      secRulesTitle: 'Sicherheitsregeln',
      secRulesNone: 'Noch keine Regeln',
      rulesBuiltin: 'Eingebaute Regeln',
      rulesBuiltinNote: 'Nach diesen Regeln arbeitet die Analyse. Ändern geht nicht, aber jede lässt sich ausschalten oder als Grundlage für eine eigene nehmen.',
      ruleNotReported: 'Niedrige Stufe: aus, bis Sie sie einschalten.',
      rulesSearchHint: 'Name, Id, Muster oder Feld',
      ruleDeleted: 'Regel gelöscht',
      copyIt: 'Kopieren',
      ruleMakeOwn: 'Eigene Regel daraus machen',
      rulesNoneText: 'Fügen Sie eine Regel hinzu oder importieren Sie einen geteilten Satz, um den Verkehr nach eigenen Mustern zu prüfen.',
      ruleAdd: 'Regel hinzufügen',
      ruleTitleLabel: 'Titel des Fundes',
      ruleLevel: 'Stufe',
      rulePatternKind: 'Treffer',
      ruleContains: 'Enthält',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Groß-/Kleinschreibung ignorieren',
      ruleWhere: 'Wo suchen',
      ruleWhereHint: 'Leer lassen, um überall zu suchen.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'Anfrage-Header',
      ruleWhereReqBody: 'Anfrage-Body',
      ruleWhereRespHeader: 'Antwort-Header',
      ruleWhereRespBody: 'Antwort-Body',
      ruleHost: 'Host (optional)',
      ruleMethod: 'Methode (optional)',
      ruleWhyLabel: 'Warum wichtig (optional)',
      ruleFixLabel: 'Behebung (optional)',
      ruleDelete: 'Löschen',
      ruleNeedsPattern: 'Eine Regel braucht Titel und Muster',
      rulesMine: 'Meine Regeln',
      rulesOnN: 'An ({n})',
      rulesOffN: 'Aus ({n})',
      rulesCount: '{on} von {n} an',
      rulesShown: '{n} von {all}',
      rulesMoreN: 'Mehr anzeigen ({n})',
      rulesSort: 'Sortieren',
      rulesSortId: 'Nach Nummer',
      rulesSortName: 'Nach Name',
      rulesSortLevel: 'Hohe Stufe zuerst',
      ruleBasedOn: 'Auf Basis von {id}',
      ruleBasedOnText: 'Die Prüfung ist dieselbe wie in der eingebauten Regel, samt Bedingungen. Titel, Stufe, Host, Methode und die Listen unten sind Ihre.',
      ruleWordsHint: 'Durch Kommas getrennt. Leer: wie in der eingebauten Regel.',
      ruleNeedsTitle: 'Eine Regel braucht einen Titel',
      ruleBuiltinOn: '{id} ist weiter an und findet dasselbe',
      ruleTurnOff: 'Ausschalten',
      rulesImport: 'Importieren',
      rulesExport: 'Exportieren',
      rulesBadFile: 'Diese Datei ist keine Regelliste',
      rulesNoNew: 'Keine neuen Regeln',
      rulesImported: { one: '{n} Regel hinzugefügt', other: '{n} Regeln hinzugefügt' },
      allHostsN: 'Alle ({n})',
      noMatches: 'Keine Treffer',
      regexGroupUnclosed: 'Die Klammer ( ist nicht geschlossen',
      regexGroupUnopened: 'Eine Klammer ) zu viel',
      regexClassUnclosed: 'Die Klammer [ ist nicht geschlossen',
      regexNothingToRepeat: 'Davor steht nichts zum Wiederholen',
      regexLookAround: '(?=…), (?!…) und (?<=…) werden nicht unterstützt',
      regexBackReference: 'Verweise auf Gruppen wie \\1 werden nicht unterstützt',
      regexEscape: 'Unbekannte Folge nach \\',
      regexTooBig: 'Das Muster ist zu groß',
      regexBad: 'Fehler im Regex: {reason}',
      regexAt: '{what}, Zeichen {n}',
    },
    fr: {
      loginTitle: 'Mode bureau',
      loginText: 'Saisissez le code à 6 chiffres affiché par HttpSapsan sur le téléphone (Paramètres → Mode bureau).',
      codeLabel: 'Code',
      signIn: 'Se connecter',
      codeLen: 'Le code comporte 6 chiffres.',
      wrongCode: 'Code erroné. Tentatives restantes : {n}.',
      wrongCodeNoN: 'Code erroné.',
      rotated: 'Le code a été changé après trop de tentatives erronées. Prenez le nouveau code sur le téléphone.',
      sessionEnded: 'La session est terminée. Saisissez le code du téléphone pour vous reconnecter.',
      tooMany: 'Trop de tentatives. Attendez une minute et réessayez.',
      loginFailed: 'Échec de la connexion (HTTP {n}).',
      noConn: 'Pas de connexion au téléphone',
      connecting: 'Connexion…',
      capturing: 'Capture en cours',
      stopped: 'Capture arrêtée',
      paused: 'Mises à jour en pause',
      liveTitle: 'En direct : la liste se met à jour au fil des requêtes',
      logout: 'Déconnexion',
      exportBtn: 'Exporter',
      exportHar: 'Exporter en HAR',
      harAll: 'Toutes les requêtes ({n})',
      harFiltered: 'Filtrées ({n})',
      harPreparing: 'Préparation du HAR…',
      harFailed: 'Échec de l’export HAR',
      postmanNode: 'Exporter vers Postman…',
      postmanTitle: 'Exporter vers Postman',
      postmanName: 'Nom de la collection',
      postmanPerEp: 'Une requête par endpoint',
      postmanPerEpHint: 'Un endpoint, c’est la même méthode et le même chemin ; le dernier appel est conservé, avec sa réponse comme exemple.',
      postmanWhat: '{what} : {n}',
      postmanAllWhat: 'Toutes les requêtes',
      postmanFilteredWhat: 'Requêtes filtrées',
      postmanPreparing: 'Préparation de la collection Postman…',
      postmanFailed: 'Échec de l’export Postman',
      exportAction: 'Exporter',
      cancel: 'Annuler',
      theme_phone: 'Thème : comme sur le téléphone',
      theme_auto: 'Thème : système',
      theme_light: 'Thème : clair',
      theme_dark: 'Thème : sombre',
      theme_warm: 'Thème : sombre chaud',
      theme_dracula: 'Thème : Dracula',
      appearance: 'Apparence : thème et langue',
      themeHead: 'Thème',
      themePhone: 'Comme sur le téléphone',
      themeAuto: 'Système',
      themeLight: 'Clair',
      themeDark: 'Sombre',
      themeWarm: 'Sombre chaud',
      themeDracula: 'Dracula',
      langHead: 'Langue',
      langAuto: 'Langue du navigateur',
      searchPh: 'Filtrer : méthode, hôte, chemin, statut, appli…',
      app: 'Appli',
      noApp: 'Appli inconnue',
      sentApp: 'Envoyé depuis HttpSapsan',
      treeTitle: 'Applis',
      treeSearch: 'Chercher une appli, un hôte ou un endpoint',
      treeCollapse: 'Tout réduire',
      treeExpandAll: 'Tout développer',
      treeNothing: 'Aucun résultat',
      treeWaiting: 'Les applis apparaissent ici avec leur trafic',
      treeFilter: 'Afficher seulement ceci',
      treeUnfilter: 'Tout afficher',
      treeExpand: 'Développer',
      treeFold: 'Réduire',
      copyName: 'Copier le nom',
      treeResize: 'Faire glisser pour redimensionner l’arborescence',
      moreActions: 'Plus d’actions',
      selectedN: 'sélection : {n}',
      selectedWhat: 'Requêtes sélectionnées',
      clearBtn: 'Effacer toutes les requêtes',
      deleteShown: 'Supprimer les affichées ({n})',
      deleteShownQ: 'Supprimer {n} ?',
      clearTitle: 'Effacer toutes les requêtes ?',
      clearConfirm: 'Elles disparaîtront aussi du téléphone. Les requêtes épinglées restent.',
      clearAction: 'Effacer',
      cleared: 'Effacé',
      clearFailed: 'Impossible d’effacer (HTTP {n}).',
      deleteTitle: 'Supprimer les requêtes ?',
      deleteConfirm: 'Suppression ici et sur le téléphone : {n}.',
      deleteAction: 'Supprimer',
      deleteOne: 'Supprimer',
      deleteN: 'Supprimer ({n})',
      deleted: 'Supprimé',
      deletedN: 'Supprimées : {n}',
      deleteFailed: 'Impossible de supprimer (HTTP {n}).',
      wrapTitle: 'Retour à la ligne',
      indentN: 'Retrait {n}',
      indentTitle: 'Retrait JSON : 2 ou 4 espaces',
      highlightAll: 'Tout surligner',
      graphqlQuery: 'Requête GraphQL',
      onlyDecrypted: 'Déchiffrées seulement',
      errors: 'Erreurs',
      reset: 'Réinitialiser',
      resetFilters: 'Réinitialiser les filtres',
      shownOf: '{a} sur {b}',
      colApp: 'Appli',
      colMethod: 'Méthode',
      colStatus: 'Statut',
      colSize: 'Taille',
      pinned: 'Épinglées',
      allRequests: 'Toutes les requêtes',
      waiting: 'En attente de trafic…',
      waitingHint: 'Lancez la capture dans HttpSapsan sur le téléphone : les requêtes s’affichent ici au fur et à mesure.',
      noMatch: 'Aucun résultat pour ce filtre',
      noMatchHint: 'Requêtes masquées par le filtre : {n}.',
      newAbove: '↑ nouvelles : {n}',
      notDecrypted: 'Non déchiffré',
      metaOnly: 'Métadonnées seules',
      certRejectedPinned: 'L’appli a rejeté le certificat HttpSapsan{r} bien qu’il soit dans le magasin système : elle fait très probablement du pinning. L’hôte passe désormais sans déchiffrement, métadonnées uniquement.',
      handshakeDropped: 'L’appli a fermé la connexion pendant la négociation TLS{r} sans refuser le certificat. Les navigateurs annulent souvent ce type de requêtes ; si l’appli continue ainsi sur cet hôte, il passera sans déchiffrement.',
      certRejected: 'L’appli ne fait pas confiance au certificat HttpSapsan du magasin utilisateur{r}. Depuis Android 7, la plupart des applis ne font confiance qu’aux certificats système, sauf si elles autorisent ceux de l’utilisateur ; certaines font aussi du pinning. L’hôte passe désormais sans déchiffrement, métadonnées uniquement.',
      certRejectedMissing: 'L’appli a rejeté le certificat HttpSapsan{r} : il n’est pas installé sur le téléphone, donc aucune appli ne lui fait confiance. Installez-le depuis HttpSapsan sur le téléphone. L’hôte passe désormais sans déchiffrement, métadonnées uniquement.',
      errUnreachable: 'Serveur injoignable :{r}',
      errUpstream: 'Serveur amont :{r}',
      errTimeout: 'Délai de connexion dépassé',
      icClientGone: "L'app a cessé d'attendre pendant que la requête était retenue ; elle n'a pas été envoyée",
      icRepeatAborted: "Interrompue par HttpSapsan : la même requête vient d'être interrompue",
      icStoppedBefore: "La capture s'est arrêtée avant que la requête soit retenue ; elle n'a pas été envoyée",
      icAborted: "Interrompue par la rétention HttpSapsan : la requête n'a pas été envoyée",
      icStoppedHeld: "La capture s'est arrêtée pendant que la requête était retenue ; elle n'a pas été envoyée",
      unitB: 'o',
      unitKB: 'ko',
      unitMB: 'Mo',
      unitMs: 'ms',
      unitS: 's',
      tcpConn: 'Connexion TCP',
      errShort: 'ERR',
      selectHint: 'Sélectionnez une requête pour voir ses détails',
      keysSelect: 'choisir',
      keysOpen: 'ouvrir',
      keysSearch: 'rechercher',
      tabRequest: 'Requête',
      tabResponse: 'Réponse',
      tabFrames: 'Trames',
      copyUrl: 'Copier l’URL',
      copyCurl: 'Copier en cURL',
      exportOne: 'Exporter en HAR',
      close: 'Fermer',
      gone: 'Cette requête n’existe plus sur le téléphone.',
      unavailable: 'Indisponible : HttpSapsan sur le téléphone ne le prend pas encore en charge. Mettez-le à jour.',
      loadFailed: 'Chargement impossible : {e}',
      loading: 'Chargement…',
      connection: 'Connexion',
      noTls: 'sans TLS',
      clientAddr: 'Client {a}',
      serverAddr: 'Serveur {a}',
      kTiming: 'Durées',
      timeSend: 'Envoi',
      timeWait: 'Attente',
      timeReceive: 'Réception',
      connReused: 'La connexion était déjà ouverte',
      started: 'Début',
      duration: 'Durée',
      sentBytes: 'Envoyé : {n} o',
      receivedBytes: 'Reçu : {n} o',
      error: 'Erreur',
      pinnedYes: 'Épinglée',
      st_active: 'En cours',
      st_done: 'Terminée',
      st_error: 'Erreur',
      c1xx: 'Information',
      c2xx: 'Succès',
      c3xx: 'Redirection',
      c4xx: 'Erreur client',
      c5xx: 'Erreur serveur',
      requestLine: 'Ligne de requête',
      query: 'Paramètres de requête',
      headers: 'En-têtes',
      cookies: 'Cookies',
      body: 'Corps',
      noHeaders: 'Aucun en-tête',
      noResponse: 'Pas encore de réponse',
      ndTunnel: 'Cette connexion TLS est passée sans déchiffrement : ses en-têtes et son corps ne sont pas visibles, seulement les métadonnées. En général, l’appli ne fait pas confiance à un certificat utilisateur ; elle peut aussi faire du pinning, ou l’hôte est dans la liste d’exclusion.',
      ndTunnelPinned: 'Cette connexion TLS est passée sans déchiffrement : ses en-têtes et son corps ne sont pas visibles, seulement les métadonnées. Le certificat est dans le magasin système, donc l’appli fait très probablement du pinning, ou l’hôte est dans la liste d’exclusion.',
      ndTunnelMissing: 'Cette connexion TLS est passée sans déchiffrement : ses en-têtes et son corps ne sont pas visibles, seulement les métadonnées. Le certificat HttpSapsan n’est pas installé sur le téléphone, donc les applis ne lui font pas confiance ; l’hôte peut aussi être dans la liste d’exclusion.',
      ndTls: 'La connexion a été déchiffrée, mais elle ne transporte pas de HTTP : il n’y a donc pas d’en-têtes à afficher.',
      ndTcp: 'Il s’agit d’une simple connexion TCP, pas HTTP : seule sa taille est enregistrée.',
      m_format: 'Format',
      m_tree: 'Arbre',
      m_text: 'Texte',
      m_hex: 'Hex',
      m_image: 'Image',
      m_proto: 'Protobuf',
      pbGuessed: 'Le Content-Type n’indique pas protobuf : le corps est lu comme du protobuf, car il s’analyse comme tel.',
      pbNoSchema: 'Sans schéma : numéros de champ et types wire seulement.',
      pbMessage: 'Message {n}',
      pbFields: 'champs : {n}',
      pbTrailers: 'Trailers',
      pbCompressed: 'compressé, décompression impossible',
      pbFlag: 'protobuf',
      growing: 'en cours de réception',
      growingTitle: 'La réponse arrive encore : {n} pour l’instant. Actualisez pour voir la suite.',
      refreshBody: 'Actualiser',
      decoded: 'décodé',
      truncated: 'tronqué',
      decodedTitle: 'Décompressé selon le Content-Encoding',
      truncatedTitle: 'Le téléphone n’a conservé que le début de ce corps',
      emptyBody: 'Corps vide',
      searchBody: 'Rechercher dans le corps',
      prevMatch: 'Résultat précédent (Maj+Entrée)',
      nextMatch: 'Résultat suivant (Entrée)',
      hitsMore: 'encore {n} hors affichage',
      copyBody: 'Copier le corps',
      m_parts: 'Parties',
      saveBody: 'Enregistrer le corps dans un fichier',
      savePart: 'Enregistrer cette partie',
      saveTrunc: 'Seul le début a été enregistré : le téléphone n’a conservé qu’une partie de ce corps',
      noParts: 'Impossible de trouver les parties de ce corps multipart',
      moreBytes: '… encore {n} octets',
      moreItems: '… encore {n}',
      bigPlain: 'Le corps est volumineux : il est affiché sans coloration.',
      imageFailed: 'Impossible d’afficher l’image',
      items: 'éléments : {n}',
      keys: 'clés : {n}',
      frames: 'Trames : {n}',
      lastFrames: '{n} dernières affichées',
      noFrames: 'Aucune trame',
      copied: 'Copié',
      curlBodyFile: 'cURL copié. Enregistrez le corps binaire à part dans body.bin',
      copyFailed: 'Copie impossible',
      curlNone: 'Pas de cURL pour cette requête',
      newRequest: 'Nouvelle requête',
      paneDetails: 'Détails',
      noDrafts: 'Aucun brouillon',
      replay: 'Rejouer',
      replayTitle: 'Renvoyer cette requête telle quelle',
      clone: 'Dupliquer',
      copyPrefix: 'Copie',
      closeDraft: 'Fermer le brouillon',
      tooManyDrafts: 'Supprimez d’abord les requêtes inutiles dans « Brouillons » (50 au maximum).',
      methodLabel: 'Méthode',
      customMethod: 'Autre…',
      methodPh: 'MÉTHODE',
      send: 'Envoyer',
      sending: 'Envoi…',
      sentAs: 'Envoyée, requête n° {n}',
      openSent: 'Ouvrir',
      http1Only: 'HTTP/1.1 seulement',
      http1Title: 'Ne pas proposer HTTP/2 au serveur',
      addParam: 'Ajouter un paramètre',
      addHeader: 'Ajouter un en-tête',
      addField: 'Ajouter un champ',
      hName: 'Nom',
      hValue: 'Valeur',
      hKey: 'Clé',
      hOn: 'Envoyer cet en-tête',
      remove: 'Retirer',
      b_none: 'Aucun',
      b_text: 'Texte',
      b_json: 'JSON',
      b_form: 'Formulaire',
      noBody: 'La requête n’a pas de corps',
      formatJson: 'Formater',
      jsonError: 'JSON invalide : {e}',
      jsonJump: ' (cliquez pour y aller)',
      noCt: 'Pas d’en-tête Content-Type.',
      addCt: 'Ajouter {v}',
      binBody: 'Corps binaire, {n} octets (non modifiable)',
      binSent: 'Il est envoyé tel quel.',
      dropBody: 'Retirer le corps',
      b_mp: 'Formulaire (multipart)',
      pickFile: 'Choisir un fichier',
      pickFileTitle: 'Envoyer un fichier comme corps ; vous pouvez aussi le déposer ici',
      fileTooBig: 'Le fichier est trop volumineux : la limite est de {n}.',
      fileReadErr: 'Impossible de lire le fichier.',
      fileBody: 'Fichier {f}, {n} octets',
      asText: 'Modifier comme texte',
      addTextField: 'Ajouter un champ texte',
      addFileField: 'Ajouter un champ fichier',
      replaceFile: 'Remplacer',
      noFileName: 'sans nom de fichier',
      mpAuto: 'L’en-tête Content-Type avec le boundary est défini automatiquement.',
      mpEmpty: 'Aucun champ. Ajoutez un champ texte ou fichier, ou déposez des fichiers ici.',
      lostBody: 'Le corps ({n} octets) était trop volumineux pour être conservé après un rechargement de la page.',
      bodyTrunc: 'Le téléphone n’a conservé que le début du corps capturé : il est envoyé tronqué.',
      crlf: 'CRLF',
      crlfTitle: 'Envoyer les sauts de ligne en \\r\\n (requis pour multipart)',
      hostDiff: 'L’en-tête Host ({h}) diffère de l’hôte de l’URL ({u}).',
      clAuto: 'Content-Length est défini par le téléphone d’après le corps.',
      hasCtrl: 'Contient des caractères invisibles ou qui changent le sens d’écriture :',
      badMethod: 'La méthode ne peut contenir que des lettres latines.',
      badUrl: 'L’URL doit commencer par http:// ou https:// et indiquer un hôte.',
      badUrlSpace: 'L’URL contient une espace ou un caractère de contrôle. Encodez-le : une espace s’écrit %20.',
      badHost: 'L’adresse n’est pas valide : vérifiez l’hôte et le port.',
      varsNeedColl: 'Les variables entre doubles accolades ne fonctionnent que dans les requêtes d’une collection.',
      hostH2: 'En HTTP/2, le téléphone prend l’hôte dans l’URL (:authority) : cet en-tête Host n’est donc pas envoyé. Cochez « HTTP/1.1 seulement » pour l’envoyer.',
      sendFailed: 'Envoi impossible : {e}',
      sendBad: 'Le téléphone a refusé la requête : vérifiez la méthode et l’URL.',
      sendTooBig: 'La requête est trop volumineuse (plus de 48 Mo).',
      sendForbidden: 'Refusé (HTTP 403) : ouvrez cette page à l’adresse indiquée par HttpSapsan.',
      sendHttp: 'Envoi impossible (HTTP {n}).',
      replaying: 'Envoi…',
      sentChip: 'Envoyées',
      typeAll: 'Tout',
      ft_text: 'Texte',
      ft_image: 'Image',
      ft_media: 'Média',
      ft_binary: 'Binaire',
      colType: 'Type',
      kServer: 'Serveur',
      tlsYes: 'oui',
      // Intercept (held requests).
      icInd: { one: 'Interception : {n} retenue', other: 'Interception : {n} retenues' },
      auto_forward: 'la laisser passer telle quelle',
      auto_synthetic: 'la rejeter avec 502',
      auto_abort: 'fermer la connexion',
      heldHead: 'Retenues',
      heldHint: 'Cliquez sur une requête pour la modifier avant qu\'elle parte',
      notifyBtn: 'Notifications',
      notifyTitle: 'Afficher une notification système quand une requête est retenue alors que cet onglet est en arrière-plan',
      notifyGranted: 'Notifications activées.',
      notifyDenied: 'Les notifications de cette page sont bloquées dans les réglages du navigateur.',
      rulesBtn: 'Règles',
      rulesTitle: 'Règles d\'interception (lecture seule : elles se modifient sur le téléphone)',
      forwardAll: 'Tout laisser passer',
      forwardAllTitle: 'Envoyer telles quelles toutes les requêtes retenues',
      heldForward: 'Laisser passer',
      heldDrop: 'Rejeter',
      heldForwardTitle: 'La laisser passer telle quelle',
      heldDropTitle: 'Répondre à l\'app par 502 Bad Gateway ; le serveur ne reçoit rien',
      heldOpenTitle: 'Ouvrir dans l\'éditeur pour la modifier',
      secLeft: '{s} s',
      autoIn_forward: 'passe dans {s} s',
      autoIn_synthetic: 'rejet dans {s} s',
      autoIn_abort: 'fermeture dans {s} s',
      o_forwarded: 'laissée passer',
      o_modified: 'envoyée avec modifications',
      o_synthetic: 'rejetée (réponse {n})',
      o_aborted: 'connexion fermée',
      o_autoForwarded: 'laissée passer par le minuteur',
      o_autoSynthetic: 'rejetée par le minuteur (réponse {n})',
      o_autoAborted: 'fermée par le minuteur',
      o_clientGone: 'l\'app a cessé d\'attendre',
      o_released: 'relâchée telle quelle',
      o_notHeld: 'non retenue',
      o_repeatDropped: 'rejetée comme répétition',
      decidedPhone: 'Déjà décidé sur le téléphone : {o}.',
      decidedWeb: 'Déjà décidé dans un autre onglet : {o}.',
      decidedSystem: 'Déjà décidé : {o}.',
      decidedReleased: 'Relâchée telle quelle : l\'interception a été désactivée ou la requête supprimée sur le téléphone.',
      heldSentUnchanged: 'Laissée passer telle quelle : vos modifications n\'ont pas été envoyées. Elles restent ici pour un envoi en copie.',
      clientGone: 'L\'app n\'attend plus la réponse, la requête n\'a donc pas été envoyée.',
      heldNoLonger: 'La requête n\'est plus retenue.',
      notHeldBecause: 'non retenue : {r}',
      nh_no_observer: 'personne ne regardait',
      nh_queue_full: 'trop de requêtes retenues à la fois',
      nh_app_host_full: 'trop de requêtes retenues pour cette app et cet hôte',
      nh_bytes_full: 'les corps retenus ont pris toute la mémoire prévue',
      nh_body_too_large: 'le corps dépasse la limite',
      nh_body_unbounded: 'le corps n\'a pas de fin connue',
      nh_body_slow: 'le corps arrivait trop lentement',
      nh_excluded: 'ce type n\'est pas intercepté (gRPC, SSE, CONNECT)',
      by_phone: 'sur le téléphone',
      by_web: 'depuis le web',
      by_timer: 'par le minuteur',
      by_system: 'par HttpSapsan',
      heldFor: 'retenue {d}',
      notifHeld: 'Requête retenue',
      rulesHead: 'Règles d\'interception',
      rulesNone: 'Pas encore de règles : rien n\'est retenu.',
      ruleUnknownApp: 'app inconnue',
      ruleHold: 'Retenir',
      ruleSkip: 'Ignorer',
      ruleAnyMethod: 'toute méthode',
      ruleAnyHost: 'tout hôte',
      ruleAnyApp: 'toute app',
      ruleHttpsOnly: 'HTTPS seulement',
      ruleOff: 'désactivée',
      icTimer: 'Minuteur {s} s, puis : {a}',
      icQuic: 'QUIC est bloqué tant que l\'interception est activée : les apps repassent en TCP.',
      icNoQuic: 'QUIC n\'est pas bloqué : les requêtes en HTTP/3 passent sans être retenues.',
      icReadOnly: 'Les règles se modifient sur le téléphone.',
      icSwitch: 'Interception',
      releasedN: 'Laissées passer : {n}',
      heldDone: 'Fait',
      heldInvalid: 'Le téléphone a refusé la modification : {e}',
      heldTab: 'Retenue',
      heldHostFixed: 'Seuls le chemin et la query peuvent changer : le schéma, l\'hôte et le port restent tels quels.',
      modForward: 'Modifier et laisser passer',
      modForwardTitle: 'La laisser passer avec les modifications faites ici',
      drop502: 'Rejeter (502)',
      dropAbort: 'Fermer la connexion',
      extend15: '+15 s',
      extendTitle: 'Retenir 15 s de plus. Les apps sous OkHttp abandonnent en général après environ 7 s d\'attente, quoi qu\'affiche le minuteur.',
      sendCopy: 'Envoyer une copie',
      sendCopyTitle: 'Envoie le contenu actuel de l\'éditeur comme nouvelle requête depuis le téléphone',
      stHeld: 'pause',
      openHeld: 'Ouvrir dans l\'éditeur',
      kIntercept: 'Interception',
      origRequest: 'Requête d\'origine (avant la modification)',
      // Mocks and rewrites.
      mkBtn: 'Mocks',
      mkBtnTitle: 'Mocks et réécritures : répondre à la place du serveur, modifier requêtes et réponses',
      mkTitle: 'Mocks et réécritures',
      mkInd: { one: 'Mocks : {n} règle', other: 'Mocks : {n} règles' },
      mkIndTitle: 'Des règles de mock sont actives et modifient le trafic en direct. Cliquez pour les voir.',
      mkChip: 'Mocks',
      mkEnabled: 'Mocks activés',
      mkEnabledTitle: 'L\'interrupteur de toutes les règles. Contrairement à l\'interception, les mocks restent actifs quand la capture redémarre.',
      mkStateOn: 'actifs',
      mkStateIdle: 'aucune règle active',
      mkStateOff: 'désactivés',
      mkNew: 'Nouvelle règle',
      mkNewRule: 'Nouvelle règle',
      mkUnsaved: 'non enregistrée',
      mkImport: 'Importer',
      mkImportAdd: 'Importer et ajouter aux règles',
      mkImportReplace: 'Importer à la place de toutes les règles',
      mkExport: 'Exporter en JSON',
      mkEmpty: 'Aucune règle pour l\'instant. Créez-en une, ou ouvrez une requête et choisissez « Créer un mock à partir de cette réponse » dans son menu.',
      mkNoSel: 'Choisissez une règle à gauche',
      mkOrderHint: 'L\'ordre compte : pour chaque type de modification, c\'est la première règle active qui correspond qui s\'applique.',
      mkNotHere: 'Les règles ne touchent jamais le trafic de HttpSapsan lui-même, les hôtes exclus (non déchiffrés), les handshakes WebSocket ni CONNECT. Tant que les mocks sont actifs, QUIC est bloqué et les apps passent en TCP.',
      mkRuleOn: 'Règle active',
      mkUp: 'Monter',
      mkDown: 'Descendre',
      mkHitsTitle: 'Correspondances : {n}. Dernière fois : {t}.',
      mkHitsNever: 'N\'a pas encore servi.',
      mkShadowed: 'Sans effet : « {r} » s’applique avant aux mêmes requêtes',
      mkShadowedMock: 'Sans effet : le mock « {r} » répond à ces requêtes',
      mkBypass: 'Dans certaines applis ou toutes, ces hôtes passent sans déchiffrement (exclusion), la règle ne s’y applique donc pas : {h}',
      mkName: 'Nom',
      mkNamePh: 'Facultatif : affiché dans la liste',
      mkAction: 'Ce qu\'elle fait',
      act_mock: 'Simuler la réponse',
      act_rewriteResponse: 'Réécrire la réponse',
      act_rewriteRequest: 'Réécrire la requête',
      actShort_mock: 'Mock',
      actShort_rewriteResponse: 'Réponse',
      actShort_rewriteRequest: 'Requête',
      actHint_mock: 'HttpSapsan répond lui-même : le serveur n\'est pas appelé. Une règle d\'interception retient quand même la requête d\'abord.',
      actHint_rewriteResponse: 'La requête part au serveur ; sa réponse est modifiée au retour.',
      actHint_rewriteRequest: 'La requête est modifiée avant de partir au serveur. L\'interception et les autres règles voient la requête modifiée.',
      mkMatch: 'Quelles requêtes',
      mkHosts: 'Hôtes',
      mkHostsPh: 'api.example.com, *.example.com (vide : tout hôte)',
      mkMethods: 'Méthodes',
      mkMethodsPh: 'GET, POST (vide : toutes)',
      mkPath: 'Chemin',
      mkPathPrefix: 'commence par',
      mkPathGlob: 'masque avec *',
      mkPathPh: '/v1/users (vide : tout chemin)',
      mkQuery: 'Paramètre de query',
      mkQueryName: 'Nom',
      mkQueryValue: 'Valeur (vide : toute valeur, * permis)',
      mkApps: 'Apps',
      mkAppsPh: 'noms de paquet (vide : toute app ; ? pour le trafic sans app)',
      mkAppsSeen: 'Ajouter une app de la capture',
      mkAppsNone: 'Pas encore d\'app dans la capture.',
      mkResponse: 'Réponse',
      mkRequest: 'Requête',
      mkStatus: 'Statut',
      mkStatusKeep: 'inchangé',
      mkStatusMockHint: 'De 200 à 599 ; vide signifie 200.',
      mkStatusHint: 'De 200 à 599 ; vide garde le statut du serveur.',
      mkHeadersHint: 'HttpSapsan fixe Content-Length. Content-Type est détecté d\'après le texte ou le fichier s\'il n\'est pas indiqué ici.',
      mkHeaderOps: 'Modifications des en-têtes',
      mkOp: 'Modification',
      op_set: 'Définir',
      op_add: 'Ajouter',
      op_remove: 'Retirer',
      mkAddChange: 'Ajouter une modification',
      mkHeaderOpsHint: 'Définir remplace tous les en-têtes de ce nom, Ajouter en ajoute un, Retirer les supprime. Content-Length, Transfer-Encoding et les en-têtes hop-by-hop sont fixés par HttpSapsan.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding et les en-têtes hop-by-hop ne peuvent pas être modifiés.',
      mkMethod: 'Méthode',
      mkMethodKeep: 'inchangée',
      mkNewPath: 'Nouveau chemin',
      mkNewPathPh: '/v2/users (sans query ; vide : inchangé)',
      mkQueryOps: 'Modifications des paramètres de query',
      mkAddParam: 'Ajouter un paramètre',
      bk_keep: 'Inchangé',
      bk_empty: 'Vide',
      bk_inline: 'Texte',
      bk_file: 'Fichier',
      bk_findReplace: 'Rechercher et remplacer',
      mkBodyEmpty: 'La réponse n\'a pas de corps.',
      mkBodyKeep: 'Le corps passe tel quel.',
      mkInlineSize: '{s} sur {n}',
      mkInlineOver: 'Plus de {n} : enregistrez-le comme fichier.',
      mkToFile: 'Enregistrer comme fichier',
      mkInlineHint: 'Envoyé comme texte UTF-8. Pour des données binaires ou un corps de plus de 1 Mo, utilisez un fichier.',
      mkWholeHint: 'Remplace tout le corps. Une réponse compressée est envoyée décompressée.',
      mkBinary: 'Corps binaire, {n}',
      mkReplaceText: 'Toutes les règles du téléphone sont remplacées par celles du fichier, et les fichiers de corps des règles retirées sont supprimés.',
      mkBinToText: 'Remplacer par du texte',
      mkPick: 'Choisir un fichier',
      mkPickOther: 'Choisir un autre fichier',
      mkDrop: 'ou déposez-le ici (jusqu\'à {n})',
      mkUploading: 'Envoi : {p} %',
      mkUploadFail: 'Impossible d\'envoyer le fichier : {e}',
      mkFileTooBig: 'Le fichier dépasse {n}.',
      mkNoSpace: 'Les fichiers de corps occupent déjà {n} sur le téléphone : supprimez d\'abord quelques règles.',
      mkFileHint: 'Envoyé depuis le stockage du téléphone au fil de la lecture, jamais chargé en entier. Content-Type et Content-Length viennent du fichier s\'ils ne sont pas indiqués plus haut.',
      mkUseFileType: 'Utiliser le type du fichier : {type}',
      mkFileReqHint: 'Envoyé depuis le stockage du téléphone à la place du corps de la requête.',
      mkFind: 'Rechercher',
      mkReplace: 'Remplacer par',
      mkRegex: 'Expression régulière',
      mkIgnoreCase: 'Ignorer la casse',
      mkAddPair: 'Ajouter une paire',
      mkFrHint: 'Les corps compressés sont décompressés et envoyés sans compression. Les corps de plus de {n} et les flux (gRPC, SSE) passent inchangés. Dans une expression régulière, $1 insère le premier groupe.',
      mkDelay: 'Délai',
      mkDelayL: 'Délai avant la réponse, en secondes',
      mkDelayHint: 'De 0 à {n} s. Fonctionne avec tout type de règle.',
      mkSave: 'Enregistrer',
      mkSaved: 'Enregistré sur le téléphone.',
      mkRuleGone: 'Cette règle a été supprimée sur le téléphone. L’enregistrement la créera à nouveau.',
      mkRevert: 'Annuler les modifications',
      mkDelete: 'Supprimer la règle',
      mkDelTitle: 'Supprimer la règle ?',
      mkDelText: 'La règle « {n} » sera retirée du téléphone.',
      mkDelFile: 'Son fichier de corps {f} est aussi supprimé, sans retour possible.',
      mkDiscardTitle: 'Abandonner les modifications ?',
      mkDiscardText: 'La règle dans l\'éditeur a des modifications non enregistrées.',
      mkDiscard: 'Abandonner',
      mkReplaceTitle: 'Remplacer toutes les règles ?',
      mkReplaceOk: 'Remplacer',
      mkImported: 'Règles importées : {n}.',
      mkMissing: 'Désactivées jusqu\'à ce que leur fichier de corps soit choisi à nouveau : {ids}.',
      mkImportBad: 'Import impossible : {e}',
      mkErrRule: 'Règle #{n} : {e}',
      mkFromFlow: 'Créer un mock à partir de cette réponse',
      mkFromReq: 'Créer un mock',
      mkFromFlowNo: 'Impossible de créer le mock : {e}',
      tagMock: 'Mock',
      tagRewritten: 'Réécrite',
      tagMockTitle: 'Répondue par la règle de mock #{n} : le serveur n\'a pas été appelé',
      tagReqTitle: 'Requête réécrite par la règle #{n}',
      tagRespTitle: 'Réponse réécrite par la règle #{n}',
      kMock: 'Mocks',
      tr_request: 'requête réécrite (#{n})',
      tr_mock: 'répondue par un mock (#{n})',
      tr_response: 'réponse réécrite (#{n})',
      tr_body: 'corps modifié',
      tr_delay: 'retardée de {d}',
      tr_skipped: 'règle #{n} ignorée : {r}',
      sk_body_too_large: 'le corps dépasse la limite pour les modifications',
      sk_body_slow: 'le corps est arrivé trop lentement',
      sk_streaming: 'un flux (gRPC, SSE)',
      sk_undecodable: 'le corps n\'a pas pu être décompressé',
      sk_file_missing: 'le fichier de corps est introuvable',
      sk_bad_url: 'la nouvelle URL n’a pas pu être construite',
      sk_client_body: 'le corps envoyé par l\'app n\'a pas pu être lu',
      origReqMock: 'Requête avant sa modification par la règle #{n}',
      origRespMock: 'Réponse avant sa modification par la règle #{n}',
      mkSameBody: 'inchangé',
      mkBodyNotKept: 'modifié (l\'original n\'est pas conservé)',
      me_name: 'le nom dépasse 200 caractères',
      me_delay: 'le délai doit être compris entre 0 et 60 s',
      me_status: 'le statut doit être un nombre de 200 à 599',
      me_notHeader: '{h} n\'est pas un en-tête',
      me_headerName: 'nom d\'en-tête invalide {h}',
      me_locked: '{h} ne peut pas être modifié : HttpSapsan le fixe',
      me_headerValue: 'la valeur de l\'en-tête {h} contient un saut de ligne ou un caractère interdit',
      me_method: 'méthode invalide {m}',
      me_newPath: 'le nouveau chemin doit commencer par / et ne contenir ni query, ni espace, ni guillemets, ni accolades, ni < > [ ] | \\ ^ `, ni caractère de contrôle (encodez-les avec %)',
      me_hostInvalid: 'pas un hôte : {h}. Saisissez un nom comme api.example.com, sans https:// ni chemin ; un port après deux-points',
      me_pathStar: '« Commence par » compare le texte tel quel, * compris. Pour un masque, choisissez « Masque avec * »',
      me_replaceLong: 'un texte à rechercher ou de remplacement dépasse 64 Ko',
      me_inlineTotal: 'les corps texte de toutes les règles occupent ensemble plus de {n} Mo : enregistrez les gros comme fichiers',
      me_queryParam: 'un paramètre de query contient des caractères de contrôle ou est trop long',
      me_inline: 'un corps texte fait au plus 1 Mo : utilisez un fichier',
      me_noFile: 'aucun fichier de corps choisi',
      me_fileMissing: 'le fichier de corps est introuvable : choisissez-le à nouveau',
      me_fileBig: 'le fichier de corps dépasse 100 Mo',
      me_frMock: 'un mock répond avec un corps entier : rechercher et remplacer sert aux réécritures',
      me_frPairs: 'rechercher et remplacer demande de 1 à {n} paires',
      me_frEmpty: 'un champ « Rechercher » est vide',
      me_regex: 'expression régulière invalide : {e}',
      me_maxRules: '{n} règles au maximum',
      me_notJson: 'ce n\'est pas un fichier JSON',
      ff_noResp: 'la requête n\'a pas de réponse',
      ff_active: 'la réponse n\'est pas encore terminée',
      ff_cut: 'le téléphone n\'a gardé que le début du corps, il ne peut donc pas être copié en entier',
      ff_undecodable: 'le corps de la réponse n\'a pas pu être décompressé',
      requestsN: { one: '{n} requête', other: '{n} requêtes' },
      shownRequestsN: { one: '{n} requête affichée', other: '{n} requêtes affichées' },
      navTraffic: 'Trafic',
      navColls: 'Collections',
      navDrafts: 'Brouillons',
      segRequests: 'Requêtes',
      tabParams: 'Paramètres',
      keysSend: 'envoyer',
      closeTab: 'Fermer l’onglet',
      closeOthers: 'Fermer les autres onglets',
      changedMark: 'Modifiée',
      changedKept: 'Modifiée, l’original est conservé',
      changedSaved: 'Modifiée, non enregistrée',
      revert: 'Rétablir',
      keptDraft: 'Conservée dans les brouillons',
      draftsHint: 'Les requêtes que vous écrivez ou modifiez restent ici tant que l’onglet du navigateur est ouvert.',
      respEmpty: 'La réponse s’affichera ici après l’envoi de la requête',
      layCol: 'Superposé',
      layRow: 'Côte à côte',
      layNarrow: 'Pas assez de place : élargissez la fenêtre',
      modeEdit: 'Modifier',
      modeView: 'Afficher',
      addCookie: 'Ajouter un cookie',
      heldNone: 'Rien n’est retenu pour l’instant',
      heldOff: 'L’interception est désactivée',
      coNew: 'Nouvelle collection',
      coImport: 'Importer',
      coExport: 'Exporter pour Postman',
      coSearch: 'Rechercher dans les collections',
      coEmpty: 'Aucune collection pour l’instant',
      coEmptyHint: 'Enregistrez des requêtes du trafic ou déposez ici un fichier de collection Postman. Les collections sont conservées sur le téléphone.',
      coNewFolder: 'Nouveau dossier',
      coRename: 'Renommer',
      coVars: 'Variables',
      coVarsHint: 'Une requête peut les utiliser sous la forme {{name}}.',
      coAddVar: 'Ajouter une variable',
      coVarsPick: 'Ce qui est coché devient des variables de « {name} ». Les valeurs viennent déjà des requêtes.',
      coVarsNone: 'Sans variables',
      coVarInUrl: '{name} dans l’URL',
      coVarUpdate: 'sera mise à jour',
      coVarsN: 'variables : {n}',
      coVarTaken: 'Ce nom existe déjà',
      coExportTitle: 'Exporter aussi les valeurs ?',
      coExportText: 'Les variables peuvent contenir des jetons et des clés. Ce qui est écrit dans les requêtes elles-mêmes va tel quel dans le fichier.',
      coExportWith: 'Avec les valeurs',
      coCreate: 'Créer',
      coDelQ: 'Supprimer « {c} » ?',
      coDelColl: 'La collection est supprimée du téléphone : {n}. Cette action est irréversible.',
      coDelItem: 'Sera supprimé de la collection sur le téléphone avec tout son contenu. Cette action est irréversible.',
      coImported: '« {c} » importée : {n}',
      coFailed: 'Le téléphone a refusé : {e}',
      coSaveTo: 'Enregistrer dans une collection',
      coSaveTitle: 'Enregistrer dans une collection',
      coReqName: 'Nom de la requête',
      coWhich: 'Collection',
      coNewOpt: 'Nouvelle collection…',
      coAdded: 'Ajouté à « {c} » : {n}',
      coSame: 'déjà présentes : {n}',
      coNoBody: 'sans corps complet : {n}',
      coNothing: 'Aucune requête HTTP à enregistrer ici',
      coSaved: 'Enregistré',
      coAuth: 'Autorisation : {a}',
      coNoValue: 'Pas de valeur pour : {v}. Définissez-la dans les variables de la collection.',
      coErrTooMany: 'Il peut y avoir au plus {n} collections. Supprimez-en une d’abord.',
      coErrTooLarge: 'Une collection peut faire au plus {n} Mo.',
      coErrTooManyItems: 'Une collection peut contenir au plus {n} dossiers et requêtes.',
      coErrGone: 'La collection n’existe plus.',
      coErrItemGone: 'Cet élément n’est plus dans la collection.',
      coErrVarName: 'Le nom ne peut pas contenir d’accolades',
      coErrFormat: 'Ce n’est pas une collection Postman au format v2.1 ou v2.0.',
      coErrComplex: 'Le fichier de la collection est endommagé ou trop complexe.',
      coErrStorage: 'Impossible d’écrire dans le stockage du téléphone. Vérifiez l’espace libre.',
      coErrNotJson: 'Ce n’est pas un fichier de collection (JSON attendu).',
      coVarDelText: 'Requêtes qui ne partiront pas sans elle : {n}',
      coChanged: 'Remplacer la requête sur le téléphone ?',
      coChangedText: 'Elle a été modifiée après sa lecture par cet onglet. L’enregistrement met à sa place le contenu de cet onglet.',
      coFiles: 'Les fichiers ne sont pas conservés dans une collection Postman : choisissez-les à nouveau avant l’envoi.',
      navFinds: 'Failles',
      navSteps: 'Étapes',
      stepsEmptyText: 'Sur le téléphone, activez les images de l’écran dans l’Aperçu, appuyez sur Démarrer et utilisez l’appli. Chaque étape montre l’écran et les requêtes de ce moment.',
      stepsEmptyTitle: 'Aucune étape pour l’instant',
      stepN: 'Étape {n}',
      stepBefore: 'Avant',
      stepAfter: 'Après',
      stepBackgroundN: 'En arrière-plan : {n}',
      pictureProtected: 'L’appli ne permet pas de filmer cet écran',
      pictureHidden: 'L’appli n’était pas à l’écran',
      pictureStopped: 'L’enregistrement de l’écran était déjà terminé',
      pictureGone: 'Supprimée pour libérer de l’espace',
      stepOnScreen: 'Ce qu’il y avait à l’écran',
      stepsSelectedN: 'Sélectionnées : {n}',
      stepsSelectAll: 'Tout sélectionner',
      stepsDeleteTitle: { one: 'Supprimer {n} étape ?', other: 'Supprimer {n} étapes ?' },
      stepsDeleteText: 'Les images sont supprimées aussi. Les requêtes restent dans la liste.',
      report: 'Rapport',
      reportReview: 'Tout ce qui figure sur ces images ira dans le rapport. Noircissez ce que les autres ne doivent pas voir, ou retirez l’image.',
      reportHide: 'Masquer les jetons et les mots de passe',
      reportHideOn: 'Les noms, adresses et autres données personnelles des requêtes restent tels quels.',
      reportHideOff: 'Quiconque ouvre le rapport verra les jetons et les mots de passe, et pourrait entrer dans le compte.',
      reportBodies: 'Corps des requêtes et des réponses',
      reportPaint: 'Noircir',
      reportTakeOut: 'Retirer l’image',
      reportPutBack: 'Remettre',
      reportTakenOut: 'L’image a été retirée',
      reportSave: 'Enregistrer',
      reportHidden: 'masqué',
      reportMessages: 'Messages',
      goBack: 'Précédent',
      goOn: 'Suivant',
      reportCut: 'Seul le début est affiché, {size} au total',
      reportNoteHidden: 'Les jetons, les mots de passe et les cookies sont masqués. Un même numéro désigne une même valeur.',
      reportNoteTime: 'Les images et les requêtes sont associées uniquement par le temps : rien ne garantit que cet écran les ait envoyées.',
      choose: 'Choisir',
      undo: 'Annuler',
      done: 'Terminé',
      reportPaintHint: 'Tracez un rectangle sur ce que les autres ne doivent pas voir.',
      reportTooBig: 'Le rapport est trop volumineux. Choisissez moins d’étapes.',
      findingsOff: 'La recherche de failles est désactivée dans les réglages de l\'app.',
      findings: 'Failles de sécurité',
      findingsNone: 'Rien trouvé',
      findingsNoneText: 'Les fuites et les points faibles des requêtes capturées apparaîtront ici.',
      findingsSaveFalse: 'Enregistrer les fausses dans un fichier',
      findingsNoFalse: 'Aucune faille n\'est encore marquée comme fausse',
      findingsOpen: 'Ouvertes',
      findingsConfirmed: 'Confirmées',
      findingsNoOpen: 'Aucune faille ouverte',
      findingsNoOpenText: 'Les nouvelles apparaîtront ici.',
      findingsNoConfirmed: 'Aucune faille confirmée pour l\'instant',
      findingsNoConfirmedText: 'Ouvrez une faille et touchez « Confirmée » si le problème est réel.',
      findingsNoFalseText: 'Ouvrez une faille et touchez « Fausse » s\'il n\'y a pas de problème.',
      findingCheck: 'à vérifier',
      findingConfirmed: 'Confirmée',
      findingFalse: 'Fausse',
      findingsFalse: 'Fausses',
      findingWhy: 'Pourquoi c\'est important',
      endpointsN: 'Endpoints ({n})',
      findingFix: 'Comment corriger',
      findingRequests: 'Requêtes avec cette faille',
      findingSave: 'Enregistrer',
      findingSaved: 'Enregistrée',
      findingSavedText: 'Enregistrée avec sa requête. Elle reste dans « Failles enregistrées » même si vous supprimez le trafic.',
      findingsSaved: 'Failles enregistrées',
      findingUnsaveTitle: 'Supprimer la faille enregistrée ?',
      findingUnsaveText: 'Les requêtes enregistrées avec elle seront aussi supprimées.',
      findingsSavedNone: 'Aucune faille enregistrée',
      findingsSavedNoneText: 'Ouvrez une faille et touchez « Enregistrer ». Elle reste ici même sans sa requête, son hôte ou son application.',
      findingRequestHeader: 'En-tête de la requête',
      findingResponseHeader: 'En-tête de la réponse',
      riskHigh: 'Élevé',
      riskMedium: 'Moyen',
      riskLow: 'Faible',
      findingsHigh: 'Élevées',
      findingsMedium: 'Moyennes',
      findingsLow: 'Faibles',
      bodyHint: 'Corps de la requête',
      mockResponseBodyHint: 'Corps de la réponse',
      showValue: 'Afficher la valeur',
      hideValue: 'Masquer la valeur',
      fdSecretSent: 'L\'application envoie une clé secrète {name}',
      fdSecretAnswer: 'Clé secrète {name} dans une réponse',
      fdSecretWhy: 'Quiconque voit ce trafic peut prendre la clé et agir au nom du service : lire ses données ou dépenser son argent.',
      fdSecretFix: 'Révoquez la clé, créez-en une nouvelle et gardez-la uniquement sur le serveur.',
      fdTokenElsewhere: 'Le jeton de {host} part vers un autre site',
      fdTokenElsewhereWhy: 'Celui qui reçoit le jeton peut se connecter à la place de l\'utilisateur.',
      fdTokenElsewhereFix: 'N\'envoyez le jeton qu\'au serveur qui l\'a émis.',
      fdPasswordUrl: 'Mot de passe dans l\'URL',
      fdPasswordUrlWhy: 'Les URL restent dans les journaux du serveur, et le mot de passe avec elles.',
      fdPasswordUrlFix: 'Envoyez le mot de passe dans le corps d\'une requête POST.',
      fdTokenUrl: 'Jeton d\'accès dans l\'URL',
      fdTokenUrlWhy: 'Les URL restent dans les journaux et l\'historique. Celui qui les y lit entre dans le compte.',
      fdTokenUrlFix: 'Envoyez le jeton dans l\'en-tête Authorization.',
      fdCleartextLogin: 'Connexion sans chiffrement',
      fdCleartextLoginWhy: 'Toute personne sur le même Wi-Fi voit le mot de passe ou la session et peut se connecter à la place de l\'utilisateur.',
      fdCleartext: 'Requêtes sans chiffrement',
      fdCleartextWhy: 'Toute personne sur le même Wi-Fi peut les lire et les modifier.',
      fdPersonalClear: 'Données personnelles sans chiffrement',
      fdPersonalClearWhy: 'Toute personne sur le même Wi-Fi peut lire le téléphone, le nom ou la date de naissance de l\'utilisateur.',
      fdCleartextFix: 'Passez à HTTPS et désactivez le HTTP simple dans l\'application.',
      fdJwtUnsigned: 'Jeton sans signature',
      fdJwtGuessable: 'Jeton avec une clé facile à deviner : {key}',
      fdJwtForgeWhy: 'N\'importe qui peut créer un tel jeton pour n\'importe quel utilisateur et se connecter avec.',
      fdJwtForgeFix: 'Signez les jetons avec une longue clé aléatoire et refusez ceux sans signature.',
      fdJwtLong: { one: 'Le jeton est valable {n} jour', other: 'Le jeton est valable {n} jours' },
      fdJwtForever: 'Le jeton n\'expire jamais',
      fdJwtLongWhy: 'Un jeton volé fonctionne pendant tout ce temps.',
      fdJwtLongFix: 'Émettez des jetons de quelques minutes ou heures et renouvelez-les avec un refresh token.',
      fdPasswordAnswer: 'Mot de passe dans une réponse',
      fdPasswordAnswerWhy: 'Le serveur ne devrait jamais renvoyer un mot de passe, même haché : un hachage peut être cassé.',
      fdPasswordAnswerFix: 'Retirez ce champ de la réponse.',
      fdClientTrusted: 'L\'application fixe « {field} » elle-même',
      fdClientTrustedWhy: 'Si le serveur y croit, chacun peut mettre sa propre valeur. Modifiez-la dans la requête et voyez ce que fait le serveur.',
      fdClientTrustedFix: 'Calculez la valeur sur le serveur et ignorez celle reçue.',
      fdObjectId: 'Accès par numéro : {name}',
      fdObjectIdWhy: 'Si le serveur ne vérifie pas le propriétaire, un autre numéro ouvre les données d\'autrui. Essayez avec deux comptes à vous.',
      fdObjectIdFix: 'Vérifiez sur le serveur que l\'élément appartient à l\'utilisateur.',
      fdSharedLogin: 'Un seul identifiant pour tous : {login}',
      fdSharedLoginWhy: 'L\'application se connecte avec son propre compte. N\'importe qui peut en extraire ce mot de passe et utiliser le serveur en son nom.',
      fdSharedLoginFix: 'Retirez le mot de passe de l\'application, changez-le sur le serveur et donnez un accès propre à chaque utilisateur.',
      fdUrlPhone: 'Numéro de téléphone dans l\'URL',
      fdUrlEmail: 'Adresse e-mail dans l\'URL',
      fdUrlPersonWhy: 'Les URL restent dans les journaux des serveurs et des proxys, et il est facile d\'y mettre un autre numéro ou une autre adresse. Vérifiez la réponse du serveur avec deux comptes à vous.',
      fdUrlPersonFix: 'Envoyez-le dans le corps de la requête et vérifiez sur le serveur qui demande.',
      fdLookupPhone: 'Recherche d\'une personne par téléphone',
      fdLookupEmail: 'Recherche d\'une personne par e-mail',
      fdLookupWhy: 'Si le serveur répond à tout numéro ou adresse, on peut collecter les données d\'autrui en les essayant. Essayez avec deux comptes à vous.',
      fdLookupFix: 'Ne renvoyez que les données de l\'utilisateur connecté.',
      fdServerError: 'L\'erreur révèle des détails internes : {what}',
      fdServerErrorWhy: 'Elle montre comment sont faits le code et la base de données, ce qui facilite une attaque.',
      fdServerErrorFix: 'Répondez par un message général et gardez les détails dans le journal du serveur.',
      fdDatabase: 'Adresse de base de données avec son mot de passe',
      fdDatabaseWhy: 'Quiconque la voit peut se connecter à la base et tout lire ou modifier, si elle est ouverte sur Internet.',
      fdDatabaseFix: 'Changez le mot de passe, gardez l\'adresse uniquement sur le serveur et fermez la base aux connexions extérieures.',
      fdServerFile: 'Le serveur livre un de ses fichiers : {what}',
      fdServerFileWhy: 'Les fichiers du serveur ne sont pas destinés aux utilisateurs. Un seul suffit souvent à montrer que d\'autres sont lisibles, mots de passe compris.',
      fdServerFileFix: 'Ne construisez pas de chemins de fichiers à partir de ce qu\'envoie l\'application et vérifiez que le code est exécuté, pas envoyé comme texte.',
      fdJavaObject: 'L\'application envoie un objet Java',
      fdJavaObjectWhy: 'Si le serveur le décode sans contrôle, un objet modifié peut lui faire exécuter le code d\'un autre.',
      fdJavaObjectFix: 'Envoyez des données simples, comme du JSON. Si les objets Java sont nécessaires, n\'autorisez que des classes connues.',
      fdInternal: 'Adresse interne dans une réponse',
      fdInternalWhy: 'Elle montre comment est fait le réseau derrière le serveur.',
      fdInternalFix: 'Ne donnez que des adresses publiques.',
      fdVersion: 'Le serveur annonce sa version : {version}',
      fdVersionWhy: 'Les failles connues de cette version sont faciles à trouver.',
      fdVersionFix: 'Masquez la version dans les réglages du serveur.',
      fdCard: 'Numéro de carte complet dans une réponse',
      fdCardWhy: 'Celui qui reçoit la réponse reçoit le numéro de carte.',
      fdCardFix: 'N\'envoyez que les quatre derniers chiffres.',
      fdTrackerEmail: 'L\'adresse e-mail part vers l\'analytique',
      fdTrackerPhone: 'Le numéro de téléphone part vers l\'analytique',
      fdTrackerLocation: 'La position part vers l\'analytique',
      fdTrackerIban: 'Le numéro de compte bancaire part vers l\'analytique',
      fdTrackerWhy: 'Une autre entreprise reçoit les données personnelles de l\'utilisateur, souvent à son insu.',
      fdTrackerFix: 'Ne les envoyez pas ou remplacez-les par un identifiant aléatoire.',
      secRulesTitle: 'Règles de sécurité',
      secRulesNone: 'Pas encore de règles',
      rulesBuiltin: 'Règles intégrées',
      rulesBuiltinNote: 'L\'analyse suit ces règles. Elles ne se modifient pas, mais chacune peut être désactivée ou servir de base à la vôtre.',
      ruleNotReported: 'Niveau faible : désactivée tant que vous ne l\'activez pas.',
      rulesSearchHint: 'Nom, id, motif ou champ',
      ruleDeleted: 'Règle supprimée',
      copyIt: 'Copier',
      ruleMakeOwn: 'Créer la mienne à partir d\'elle',
      rulesNoneText: 'Ajoutez une règle ou importez un jeu partagé pour vérifier le trafic selon vos motifs.',
      ruleAdd: 'Ajouter une règle',
      ruleTitleLabel: 'Titre du constat',
      ruleLevel: 'Niveau',
      rulePatternKind: 'Correspondance',
      ruleContains: 'Contient',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Ignorer la casse',
      ruleWhere: 'Où chercher',
      ruleWhereHint: 'Laissez vide pour chercher partout.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'En-têtes de requête',
      ruleWhereReqBody: 'Corps de requête',
      ruleWhereRespHeader: 'En-têtes de réponse',
      ruleWhereRespBody: 'Corps de réponse',
      ruleHost: 'Hôte (facultatif)',
      ruleMethod: 'Méthode (facultatif)',
      ruleWhyLabel: 'Pourquoi c\'est important (facultatif)',
      ruleFixLabel: 'Comment corriger (facultatif)',
      ruleDelete: 'Supprimer',
      ruleNeedsPattern: 'Une règle a besoin d\'un titre et d\'un motif',
      rulesMine: 'Mes règles',
      rulesOnN: 'Activées ({n})',
      rulesOffN: 'Désactivées ({n})',
      rulesCount: '{on} sur {n} activées',
      rulesShown: '{n} sur {all}',
      rulesMoreN: 'Afficher plus ({n})',
      rulesSort: 'Trier',
      rulesSortId: 'Par numéro',
      rulesSortName: 'Par nom',
      rulesSortLevel: 'Niveau élevé d\'abord',
      ruleBasedOn: 'Basée sur {id}',
      ruleBasedOnText: 'La vérification est celle de la règle intégrée, conditions comprises. Le titre, le niveau, l\'hôte, la méthode et les listes ci-dessous sont à vous.',
      ruleWordsHint: 'Séparés par des virgules. Vide : comme dans la règle intégrée.',
      ruleNeedsTitle: 'Une règle a besoin d\'un titre',
      ruleBuiltinOn: '{id} reste activée et trouvera la même chose',
      ruleTurnOff: 'Désactiver',
      rulesImport: 'Importer',
      rulesExport: 'Exporter',
      rulesBadFile: 'Ce fichier n\'est pas une liste de règles',
      rulesNoNew: 'Aucune nouvelle règle',
      rulesImported: { one: '{n} règle ajoutée', other: '{n} règles ajoutées' },
      allHostsN: 'Tous ({n})',
      noMatches: 'Aucun résultat',
      regexGroupUnclosed: 'La parenthèse ( n\'est pas fermée',
      regexGroupUnopened: 'Une parenthèse ) en trop',
      regexClassUnclosed: 'Le crochet [ n\'est pas fermé',
      regexNothingToRepeat: 'Rien avant à répéter',
      regexLookAround: '(?=…), (?!…) et (?<=…) ne sont pas pris en charge',
      regexBackReference: 'Les références aux groupes, comme \\1, ne sont pas prises en charge',
      regexEscape: 'Séquence inconnue après \\',
      regexTooBig: 'Le motif est trop grand',
      regexBad: 'Erreur dans la regex : {reason}',
      regexAt: '{what}, caractère {n}',
    },
    tr: {
      loginTitle: 'Masaüstü modu',
      loginText: 'Telefondaki HttpSapsan\'da gösterilen 6 haneli kodu girin (Ayarlar → Masaüstü modu).',
      codeLabel: 'Kod',
      signIn: 'Oturum aç',
      codeLen: 'Kod 6 hanelidir.',
      wrongCode: 'Yanlış kod. Kalan deneme: {n}.',
      wrongCodeNoN: 'Yanlış kod.',
      rotated: 'Çok fazla yanlış denemeden sonra kod değiştirildi. Yeni kodu telefondan alın.',
      sessionEnded: 'Oturum sona erdi. Yeniden girmek için telefondaki kodu girin.',
      tooMany: 'Çok fazla deneme. Bir dakika bekleyip tekrar deneyin.',
      loginFailed: 'Oturum açılamadı (HTTP {n}).',
      noConn: 'Telefonla bağlantı yok',
      connecting: 'Bağlanılıyor…',
      capturing: 'Yakalanıyor',
      stopped: 'Yakalama durduruldu',
      paused: 'Güncellemeler duraklatıldı',
      liveTitle: 'Canlı: liste, istekler gerçekleştikçe güncellenir',
      logout: 'Oturumu kapat',
      exportBtn: 'Dışa aktar',
      exportHar: 'HAR olarak dışa aktar',
      harAll: 'Tüm istekler ({n})',
      harFiltered: 'Filtrelenen ({n})',
      harPreparing: 'HAR hazırlanıyor…',
      harFailed: 'HAR dışa aktarılamadı',
      postmanNode: 'Postman\'e aktar…',
      postmanTitle: 'Postman\'e aktar',
      postmanName: 'Koleksiyon adı',
      postmanPerEp: 'Uç nokta başına bir istek',
      postmanPerEpHint: 'Uç nokta, aynı yöntem ve yoldur; en son çağrı, yanıtı örnek olarak eklenmiş şekilde saklanır.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'Tüm istekler',
      postmanFilteredWhat: 'Filtrelenen istekler',
      postmanPreparing: 'Postman koleksiyonu hazırlanıyor…',
      postmanFailed: 'Postman\'e aktarılamadı',
      exportAction: 'Dışa aktar',
      cancel: 'İptal',
      theme_phone: 'Tema: telefondaki gibi',
      theme_auto: 'Tema: sistem',
      theme_light: 'Tema: açık',
      theme_dark: 'Tema: koyu',
      theme_warm: 'Tema: koyu, sıcak',
      theme_dracula: 'Tema: Dracula',
      appearance: 'Görünüm: tema ve dil',
      themeHead: 'Tema',
      themePhone: 'Telefondaki gibi',
      themeAuto: 'Sistem',
      themeLight: 'Açık',
      themeDark: 'Koyu',
      themeWarm: 'Koyu, sıcak',
      themeDracula: 'Dracula',
      langHead: 'Dil',
      langAuto: 'Tarayıcı dili',
      searchPh: 'Filtre: yöntem, host, yol, durum, uygulama…',
      app: 'Uygulama',
      noApp: 'Bilinmeyen uygulama',
      sentApp: 'HttpSapsan\'dan gönderildi',
      treeTitle: 'Uygulamalar',
      treeSearch: 'Uygulama, host veya uç nokta bulun',
      treeCollapse: 'Tümünü daralt',
      treeExpandAll: 'Tümünü genişlet',
      treeNothing: 'Hiçbir şey bulunamadı',
      treeWaiting: 'Uygulamalar trafikleriyle birlikte burada görünür',
      treeFilter: 'Yalnızca bunu göster',
      treeUnfilter: 'Tümünü göster',
      treeExpand: 'Genişlet',
      treeFold: 'Daralt',
      copyName: 'Adı kopyala',
      treeResize: 'Ağacı yeniden boyutlandırmak için sürükleyin',
      moreActions: 'Diğer işlemler',
      selectedN: '{n} seçili',
      selectedWhat: 'Seçili istekler',
      clearBtn: 'Tüm istekleri temizle',
      deleteShown: 'Gösterilenleri sil ({n})',
      deleteShownQ: '{n} silinsin mi?',
      clearTitle: 'Tüm istekler temizlensin mi?',
      clearConfirm: 'Telefondan da silinecekler. Sabitlenmiş istekler kalır.',
      clearAction: 'Temizle',
      cleared: 'Temizlendi',
      clearFailed: 'Temizlenemedi (HTTP {n}).',
      deleteTitle: 'İstekler silinsin mi?',
      deleteConfirm: '{n} burada ve telefonda silinecek.',
      deleteAction: 'Sil',
      deleteOne: 'Sil',
      deleteN: 'Sil ({n})',
      deleted: 'Silindi',
      deletedN: 'Silindi: {n}',
      deleteFailed: 'Silinemedi (HTTP {n}).',
      wrapTitle: 'Uzun satırları kaydır',
      indentN: 'Girinti {n}',
      indentTitle: 'JSON girintisi: 2 veya 4 boşluk',
      highlightAll: 'Tümünü vurgula',
      graphqlQuery: 'GraphQL sorgusu',
      onlyDecrypted: 'Yalnızca şifresi çözülen',
      errors: 'Hatalar',
      reset: 'Sıfırla',
      resetFilters: 'Filtreleri sıfırla',
      shownOf: '{a} / {b}',
      colApp: 'Uygulama',
      colMethod: 'Yöntem',
      colStatus: 'Durum',
      colSize: 'Boyut',
      pinned: 'Sabitlendi',
      allRequests: 'Tüm istekler',
      waiting: 'Trafik bekleniyor…',
      waitingHint: 'Telefondaki HttpSapsan\'da yakalamayı başlatın: istekler gerçekleştikçe burada görünür.',
      noMatch: 'Filtreyle eşleşen bir şey yok',
      noMatchHint: 'Filtre tarafından gizlenen istek: {n}.',
      newAbove: '↑ {n} yeni',
      notDecrypted: 'Şifresi çözülmedi',
      metaOnly: 'Yalnızca meta veri',
      certRejectedPinned: 'Uygulama, sistem deposunda olmasına rağmen HttpSapsan sertifikasını{r} reddetti: büyük olasılıkla sertifika sabitleme kullanıyor. Host artık şifre çözme olmadan geçiyor, yalnızca meta veri.',
      handshakeDropped: 'Uygulama, sertifikayı reddetmeden TLS el sıkışması{r} sırasında bağlantıyı kapattı. Tarayıcılar bu tür istekleri sık sık iptal eder; uygulama bu hostta bunu yapmaya devam ederse host şifre çözme olmadan geçer.',
      certRejected: 'Uygulama, kullanıcı deposundaki HttpSapsan sertifikasına{r} güvenmiyor. Android 7\'den bu yana çoğu uygulama, kullanıcı sertifikalarına izin vermedikçe yalnızca sistem sertifikalarına güvenir; bazıları ayrıca sertifika sabitleme kullanır. Host artık şifre çözme olmadan geçiyor, yalnızca meta veri.',
      certRejectedMissing: 'Uygulama HttpSapsan sertifikasını{r} reddetti: telefonda yüklü değil, bu yüzden hiçbir uygulama ona güvenmiyor. Telefondaki HttpSapsan\'dan yükleyin. Host artık şifre çözme olmadan geçiyor, yalnızca meta veri.',
      errUnreachable: 'Sunucuya ulaşılamıyor:{r}',
      errUpstream: 'Sunucu tarafı:{r}',
      errTimeout: 'Bağlantı zaman aşımı',
      icClientGone: "İstek bekletilirken uygulama beklemeyi bıraktı; istek gönderilmedi",
      icRepeatAborted: "HttpSapsan tarafından kesildi: aynı istek az önce kesilmişti",
      icStoppedBefore: "Yakalama, istek bekletilemeden durdu; istek gönderilmedi",
      icAborted: "HttpSapsan bekletmesi tarafından kesildi: istek gönderilmedi",
      icStoppedHeld: "İstek bekletilirken yakalama durdu; istek gönderilmedi",
      unitB: 'B',
      unitKB: 'KB',
      unitMB: 'MB',
      unitMs: 'msn',
      unitS: 'sn',
      tcpConn: 'TCP bağlantısı',
      errShort: 'HATA',
      selectHint: 'Ayrıntılarını görmek için bir istek seçin',
      keysSelect: 'seç',
      keysOpen: 'aç',
      keysSearch: 'ara',
      tabRequest: 'İstek',
      tabResponse: 'Yanıt',
      tabFrames: 'Çerçeveler',
      copyUrl: 'URL\'yi kopyala',
      copyCurl: 'cURL olarak kopyala',
      exportOne: 'HAR olarak dışa aktar',
      close: 'Kapat',
      gone: 'Bu istek artık telefonda yok.',
      unavailable: 'Kullanılamıyor: telefondaki HttpSapsan bunu henüz desteklemiyor. Güncelleyin.',
      loadFailed: 'Yüklenemedi: {e}',
      loading: 'Yükleniyor…',
      connection: 'Bağlantı',
      noTls: 'TLS yok',
      clientAddr: 'İstemci {a}',
      serverAddr: 'Sunucu {a}',
      kTiming: 'Süreler',
      timeSend: 'Gönderme',
      timeWait: 'Bekleme',
      timeReceive: 'Alma',
      connReused: 'Bağlantı zaten açıktı',
      started: 'Başlangıç',
      duration: 'Süre',
      sentBytes: 'Gönderilen: {n} B',
      receivedBytes: 'Alınan: {n} B',
      error: 'Hata',
      pinnedYes: 'Sabitlendi',
      st_active: 'Sürüyor',
      st_done: 'Tamamlandı',
      st_error: 'Hata',
      c1xx: 'Bilgi',
      c2xx: 'Başarılı',
      c3xx: 'Yönlendirme',
      c4xx: 'İstemci hatası',
      c5xx: 'Sunucu hatası',
      requestLine: 'İstek satırı',
      query: 'Sorgu parametreleri',
      headers: 'Başlıklar',
      cookies: 'Çerezler',
      body: 'Gövde',
      noHeaders: 'Başlık yok',
      noResponse: 'Henüz yanıt yok',
      ndTunnel: 'Bu TLS bağlantısı şifre çözme olmadan geçti, bu yüzden başlıkları ve gövdesi görünmüyor, yalnızca meta veri. Genellikle uygulama kullanıcı sertifikasına güvenmez; ayrıca sertifika sabitleme kullanıyor olabilir veya host hariç tutma listesindedir.',
      ndTunnelPinned: 'Bu TLS bağlantısı şifre çözme olmadan geçti, bu yüzden başlıkları ve gövdesi görünmüyor, yalnızca meta veri. Sertifika sistem deposunda, bu yüzden uygulama büyük olasılıkla sertifika sabitleme kullanıyor veya host hariç tutma listesinde.',
      ndTunnelMissing: 'Bu TLS bağlantısı şifre çözme olmadan geçti, bu yüzden başlıkları ve gövdesi görünmüyor, yalnızca meta veri. HttpSapsan sertifikası telefonda yüklü değil, bu yüzden uygulamalar ona güvenmiyor; host ayrıca hariç tutma listesinde olabilir.',
      ndTls: 'Bağlantının şifresi çözüldü, ancak HTTP taşımıyor, bu yüzden gösterilecek başlık yok.',
      ndTcp: 'Bu, HTTP değil, düz bir TCP bağlantısı: yalnızca boyutu kaydedilir.',
      m_format: 'Biçim',
      m_tree: 'Ağaç',
      m_text: 'Metin',
      m_hex: 'Hex',
      m_image: 'Görsel',
      m_proto: 'Protobuf',
      pbGuessed: 'Content-Type protobuf belirtmiyor: gövde protobuf olarak ayrıştırılabildiği için protobuf olarak okunuyor.',
      pbNoSchema: 'Şema olmadan: yalnızca alan numaraları ve kablo türleri.',
      pbMessage: 'Mesaj {n}',
      pbFields: '{n} alan',
      pbTrailers: 'Trailer\'lar',
      pbCompressed: 'sıkıştırılmış, açılamadı',
      pbFlag: 'protobuf',
      growing: 'hâlâ geliyor',
      growingTitle: 'Yanıt hâlâ geliyor: şu ana kadar {n}. Kalanını görmek için yenileyin.',
      refreshBody: 'Yenile',
      decoded: 'açıldı',
      truncated: 'kesildi',
      decodedTitle: 'Content-Encoding\'e göre açıldı',
      truncatedTitle: 'Telefon bu gövdenin yalnızca başını sakladı',
      emptyBody: 'Boş gövde',
      searchBody: 'Gövdede ara',
      prevMatch: 'Önceki eşleşme (Shift+Enter)',
      nextMatch: 'Sonraki eşleşme (Enter)',
      hitsMore: '{n} tane daha gösterilmiyor',
      copyBody: 'Gövdeyi kopyala',
      m_parts: 'Parçalar',
      saveBody: 'Gövdeyi dosya olarak kaydet',
      savePart: 'Bu parçayı kaydet',
      saveTrunc: 'Yalnızca baş kısmı kaydedildi: telefon bu gövdenin bir kısmını sakladı',
      noParts: 'Bu multipart gövdenin parçaları bulunamadı',
      moreBytes: '… {n} bayt daha',
      moreItems: '… {n} tane daha',
      bigPlain: 'Gövde büyük, bu yüzden vurgulama olmadan gösteriliyor.',
      imageFailed: 'Görsel oluşturulamıyor',
      items: '{n} öğe',
      keys: '{n} anahtar',
      frames: 'Çerçeveler: {n}',
      lastFrames: 'son {n} tanesi gösteriliyor',
      noFrames: 'Henüz çerçeve yok',
      copied: 'Kopyalandı',
      curlBodyFile: 'cURL kopyalandı. İkili gövdeyi ayrıca body.bin olarak kaydedin',
      copyFailed: 'Kopyalanamadı',
      curlNone: 'Bu istek için cURL yok',
      newRequest: 'Yeni istek',
      paneDetails: 'Ayrıntılar',
      noDrafts: 'Taslak yok',
      replay: 'Yinele',
      replayTitle: 'Bu isteği değiştirmeden yeniden gönder',
      clone: 'Klonla',
      copyPrefix: 'Kopya',
      closeDraft: 'Taslağı kapat',
      tooManyDrafts: 'Önce "Taslaklar" bölümünde gereksiz istekleri silin (en fazla 50).',
      methodLabel: 'Yöntem',
      customMethod: 'Diğer…',
      methodPh: 'YÖNTEM',
      send: 'Gönder',
      sending: 'Gönderiliyor…',
      sentAs: 'Gönderildi, istek #{n}',
      openSent: 'Aç',
      http1Only: 'Yalnızca HTTP/1.1',
      http1Title: 'Sunucuya HTTP/2 önerme',
      addParam: 'Parametre ekle',
      addHeader: 'Başlık ekle',
      addField: 'Alan ekle',
      hName: 'Ad',
      hValue: 'Değer',
      hKey: 'Anahtar',
      hOn: 'Bu başlığı gönder',
      remove: 'Kaldır',
      b_none: 'Yok',
      b_text: 'Metin',
      b_json: 'JSON',
      b_form: 'Form',
      noBody: 'İsteğin gövdesi yok',
      formatJson: 'Biçimlendir',
      jsonError: 'Geçersiz JSON: {e}',
      jsonJump: ' (oraya gitmek için tıklayın)',
      noCt: 'Content-Type başlığı yok.',
      addCt: '{v} ekle',
      binBody: 'İkili gövde, {n} bayt (düzenlenemez)',
      binSent: 'Olduğu gibi gönderilir.',
      dropBody: 'Gövdeyi kaldır',
      b_mp: 'Form (multipart)',
      pickFile: 'Dosya seç',
      pickFileTitle: 'Gövde olarak bir dosya gönderin; dosyayı buraya da sürükleyebilirsiniz',
      fileTooBig: 'Dosya çok büyük: sınır {n}.',
      fileReadErr: 'Dosya okunamadı.',
      fileBody: 'Dosya {f}, {n} bayt',
      asText: 'Metin olarak düzenle',
      addTextField: 'Metin alanı ekle',
      addFileField: 'Dosya alanı ekle',
      replaceFile: 'Değiştir',
      noFileName: 'dosya adı yok',
      mpAuto: 'Boundary içeren Content-Type başlığı otomatik ayarlanır.',
      mpEmpty: 'Alan yok. Metin veya dosya alanı ekleyin ya da dosyaları buraya bırakın.',
      lostBody: 'Gövde ({n} bayt), sayfa yeniden yüklendiğinde saklanamayacak kadar büyüktü.',
      bodyTrunc: 'Telefon yakalanan gövdenin yalnızca başını sakladı: kısaltılmış olarak gönderilir.',
      crlf: 'CRLF',
      crlfTitle: 'Satır sonlarını \\r\\n olarak gönder (multipart için gerekir)',
      hostDiff: 'Host başlığı ({h}), URL\'deki hosttan ({u}) farklı.',
      clAuto: 'Content-Length, telefon tarafından gövdeye göre ayarlanır.',
      hasCtrl: 'Görünmez veya yön değiştiren karakterler içeriyor:',
      badMethod: 'Yöntem yalnızca Latin harfleri içerebilir.',
      badUrl: 'URL http:// veya https:// ile başlamalı ve bir host belirtmelidir.',
      badUrlSpace: 'URL bir boşluk veya denetim karakteri içeriyor. Kodlayın: boşluk %20 olur.',
      badHost: 'Adres geçerli değil: hostu ve portu kontrol edin.',
      varsNeedColl: 'Çift süslü parantez içindeki değişkenler yalnızca bir koleksiyonun isteklerinde çalışır.',
      hostH2: 'HTTP/2 üzerinden telefon, hostu URL\'den (:authority) alır, bu yüzden bu Host başlığı gönderilmez. Göndermek için "Yalnızca HTTP/1.1" seçeneğini işaretleyin.',
      sendFailed: 'Gönderilemedi: {e}',
      sendBad: 'Telefon isteği reddetti: yöntemi ve URL\'yi kontrol edin.',
      sendTooBig: 'İstek çok büyük (48 MB\'tan fazla).',
      sendForbidden: 'Reddedildi (HTTP 403): bu sayfayı HttpSapsan\'ın gösterdiği adreste açın.',
      sendHttp: 'Gönderilemedi (HTTP {n}).',
      replaying: 'Gönderiliyor…',
      sentChip: 'Gönderilen',
      typeAll: 'Tümü',
      ft_text: 'Metin',
      ft_image: 'Görsel',
      ft_media: 'Medya',
      ft_binary: 'İkili',
      colType: 'Tür',
      kServer: 'Sunucu',
      tlsYes: 'evet',
      // Intercept (held requests).
      icInd: { one: 'Bekletme modu · {n}', other: 'Bekletme modu · {n}' },
      auto_forward: 'değiştirmeden geçir',
      auto_synthetic: '502 ile reddet',
      auto_abort: 'bağlantıyı kapat',
      heldHead: 'Bekletilenler',
      heldHint: 'Gitmeden önce değiştirmek için bir isteğe tıklayın',
      notifyBtn: 'Bildirimler',
      notifyTitle: 'Bu sekme arka plandayken bir istek bekletildiğinde sistem bildirimi göster',
      notifyGranted: 'Bildirimler açık.',
      notifyDenied: 'Bu sayfanın bildirimleri tarayıcı ayarlarında engellenmiş.',
      rulesBtn: 'Kurallar',
      rulesTitle: 'Bekletme kuralları (salt okunur: telefonda değiştirilir)',
      forwardAll: 'Tümünü geçir',
      forwardAllTitle: 'Bekletilen tüm istekleri değiştirmeden gönder',
      heldForward: 'Geçir',
      heldDrop: 'Reddet',
      heldForwardTitle: 'Değiştirmeden gönder',
      heldDropTitle: 'Uygulamaya 502 Bad Gateway ile yanıt ver; sunucuya hiçbir şey gitmez',
      heldOpenTitle: 'Değiştirmek için düzenleyicide aç',
      secLeft: '{s} sn',
      autoIn_forward: '{s} sn sonra geçer',
      autoIn_synthetic: '{s} sn sonra reddedilir',
      autoIn_abort: '{s} sn sonra kapanır',
      o_forwarded: 'geçirildi',
      o_modified: 'değişikliklerle geçirildi',
      o_synthetic: 'reddedildi (yanıt {n})',
      o_aborted: 'bağlantı kapatıldı',
      o_autoForwarded: 'zamanlayıcı geçirdi',
      o_autoSynthetic: 'zamanlayıcı reddetti (yanıt {n})',
      o_autoAborted: 'zamanlayıcı kapattı',
      o_clientGone: 'uygulama beklemeyi bıraktı',
      o_released: 'değiştirilmeden bırakıldı',
      o_notHeld: 'bekletilmedi',
      o_repeatDropped: 'tekrar olarak reddedildi',
      decidedPhone: 'Telefonda zaten karar verildi: {o}.',
      decidedWeb: 'Başka bir sekmede zaten karar verildi: {o}.',
      decidedSystem: 'Zaten karar verildi: {o}.',
      decidedReleased: 'Değiştirilmeden bırakıldı: bekletme modu kapatıldı ya da istek telefonda silindi.',
      heldSentUnchanged: 'Değiştirilmeden geçirildi: düzenlemeleriniz gönderilmedi. Kopya olarak göndermek için burada duruyor.',
      clientGone: 'Uygulama artık yanıtı beklemiyor, bu yüzden istek gönderilmedi.',
      heldNoLonger: 'İstek artık bekletilmiyor.',
      notHeldBecause: 'bekletilmedi: {r}',
      nh_no_observer: 'kimse izlemiyordu',
      nh_queue_full: 'aynı anda çok fazla istek bekletiliyor',
      nh_app_host_full: 'bu uygulama ve sunucu için çok fazla bekletilen var',
      nh_bytes_full: 'bekletilen gövdeler ayrılan belleğin tamamını kapladı',
      nh_body_too_large: 'gövde sınırı aşıyor',
      nh_body_unbounded: 'gövdenin bilinen bir sonu yok',
      nh_body_slow: 'gövde çok yavaş geldi',
      nh_excluded: 'bu tür bekletilmez (gRPC, SSE, CONNECT)',
      by_phone: 'telefonda',
      by_web: 'web üzerinden',
      by_timer: 'zamanlayıcıyla',
      by_system: 'HttpSapsan tarafından',
      heldFor: '{d} bekletildi',
      notifHeld: 'İstek bekletildi',
      rulesHead: 'Bekletme kuralları',
      rulesNone: 'Henüz kural yok: hiçbir şey bekletilmiyor.',
      ruleUnknownApp: 'bilinmeyen uygulama',
      ruleHold: 'Beklet',
      ruleSkip: 'Atla',
      ruleAnyMethod: 'her yöntem',
      ruleAnyHost: 'her sunucu',
      ruleAnyApp: 'her uygulama',
      ruleHttpsOnly: 'yalnızca HTTPS',
      ruleOff: 'kapalı',
      icTimer: 'Zamanlayıcı {s} sn, sonra: {a}',
      icQuic: 'Bekletme modu açıkken QUIC engellenir, uygulamalar TCP\'ye geçer.',
      icNoQuic: 'QUIC engellenmedi: HTTP/3 üzerinden gelen istekler bekletilmeden geçer.',
      icReadOnly: 'Kurallar telefonda değiştirilir.',
      icSwitch: 'Bekletme',
      releasedN: 'Geçirildi: {n}',
      heldDone: 'Tamam',
      heldInvalid: 'Telefon değişikliği kabul etmedi: {e}',
      heldTab: 'Bekletiliyor',
      heldHostFixed: 'Yalnızca yol ve sorgu değişebilir: şema, sunucu ve bağlantı noktası olduğu gibi kalır.',
      modForward: 'Düzenle ve geçir',
      modForwardTitle: 'Burada yapılan değişikliklerle gönder',
      drop502: 'Reddet (502)',
      dropAbort: 'Bağlantıyı kapat',
      extend15: '+15 sn',
      extendTitle: '15 sn daha beklet. OkHttp kullanan uygulamalar, zamanlayıcı ne gösterirse göstersin, genelde 7 sn kadar bekledikten sonra vazgeçer.',
      sendCopy: 'Kopya gönder',
      sendCopyTitle: 'Düzenleyicide şu an olanı telefondan yeni bir istek olarak gönderir',
      stHeld: 'askıda',
      openHeld: 'Düzenleyicide aç',
      kIntercept: 'Bekletme',
      origRequest: 'Özgün istek (değişiklikten önce)',
      // Mocks and rewrites.
      mkBtn: 'Mock\'lar',
      mkBtnTitle: 'Mock\'lar ve yeniden yazma: sunucu yerine yanıt vermek, istekleri ve yanıtları değiştirmek',
      mkTitle: 'Mock\'lar ve yeniden yazma',
      mkInd: { one: 'Mock\'lar: {n} kural', other: 'Mock\'lar: {n} kural' },
      mkIndTitle: 'Mock kuralları açık ve canlı trafiği değiştiriyor. Görmek için tıklayın.',
      mkChip: 'Mock\'lar',
      mkEnabled: 'Mock\'lar açık',
      mkEnabledTitle: 'Tüm kuralların anahtarı. Bekletmenin aksine mock\'lar, yakalama yeniden başladığında açık kalır.',
      mkStateOn: 'etkin',
      mkStateIdle: 'açık kural yok',
      mkStateOff: 'kapalı',
      mkNew: 'Yeni kural',
      mkNewRule: 'Yeni kural',
      mkUnsaved: 'kaydedilmedi',
      mkImport: 'İçe aktar',
      mkImportAdd: 'İçe aktar ve kurallara ekle',
      mkImportReplace: 'Tüm kuralların yerine içe aktar',
      mkExport: 'JSON olarak dışa aktar',
      mkEmpty: 'Henüz kural yok. Yeni bir kural oluşturun ya da bir isteği açıp menüsünden "Bu yanıttan mock oluştur"u seçin.',
      mkNoSel: 'Soldan bir kural seçin',
      mkOrderHint: 'Sıra önemlidir: her değişiklik türü için eşleşen ilk açık kural kullanılır.',
      mkNotHere: 'Kurallar HttpSapsan\'ın kendi trafiğine, atlanan hostlara (şifre çözülmez), WebSocket el sıkışmalarına ve CONNECT\'e asla dokunmaz. Mock\'lar açıkken QUIC engellenir, böylece uygulamalar TCP kullanır.',
      mkRuleOn: 'Kural açık',
      mkUp: 'Yukarı taşı',
      mkDown: 'Aşağı taşı',
      mkHitsTitle: 'Eşleşme: {n}. Son kez: {t}.',
      mkHitsNever: 'Henüz eşleşmedi.',
      mkShadowed: 'Etkisiz: aynı isteklerde önce “{r}” uygulanıyor',
      mkShadowedMock: 'Etkisiz: bu istekleri “{r}” mock kuralı yanıtlıyor',
      mkBypass: 'Bazı uygulamalarda veya tümünde bu hostlar şifre çözmeden geçer (hariç tutma), bu yüzden kural orada uygulanmaz: {h}',
      mkName: 'Ad',
      mkNamePh: 'İsteğe bağlı: listede görünür',
      mkAction: 'Ne yapar',
      act_mock: 'Yanıtı taklit et',
      act_rewriteResponse: 'Yanıtı yeniden yaz',
      act_rewriteRequest: 'İsteği yeniden yaz',
      actShort_mock: 'Mock',
      actShort_rewriteResponse: 'Yanıt',
      actShort_rewriteRequest: 'İstek',
      actHint_mock: 'HttpSapsan kendisi yanıt verir: sunucu çağrılmaz. Bir bekletme kuralı isteği yine önce bekletir.',
      actHint_rewriteResponse: 'İstek sunucuya gider; yanıtı dönüş yolunda değiştirilir.',
      actHint_rewriteRequest: 'İstek sunucuya gitmeden önce değiştirilir. Bekletme ve diğer kurallar değişmiş isteği görür.',
      mkMatch: 'Hangi istekler',
      mkHosts: 'Hostlar',
      mkHostsPh: 'api.example.com, *.example.com (boş: her host)',
      mkMethods: 'Yöntemler',
      mkMethodsPh: 'GET, POST (boş: hepsi)',
      mkPath: 'Yol',
      mkPathPrefix: 'şununla başlar',
      mkPathGlob: '* ile maske',
      mkPathPh: '/v1/users (boş: her yol)',
      mkQuery: 'Query parametresi',
      mkQueryName: 'Ad',
      mkQueryValue: 'Değer (boş: herhangi, * kullanılabilir)',
      mkApps: 'Uygulamalar',
      mkAppsPh: 'paket adları (boş: her uygulama; uygulamasız trafik için ?)',
      mkAppsSeen: 'Yakalamadan uygulama ekle',
      mkAppsNone: 'Yakalamada henüz uygulama yok.',
      mkResponse: 'Yanıt',
      mkRequest: 'İstek',
      mkStatus: 'Durum',
      mkStatusKeep: 'değişmez',
      mkStatusMockHint: '200 ile 599 arası; boş 200 demektir.',
      mkStatusHint: '200 ile 599 arası; boş bırakılırsa sunucunun durumu kalır.',
      mkHeadersHint: 'Content-Length\'i HttpSapsan ayarlar. Content-Type burada verilmezse metinden veya dosyadan algılanır.',
      mkHeaderOps: 'Başlık değişiklikleri',
      mkOp: 'Değişiklik',
      op_set: 'Ayarla',
      op_add: 'Ekle',
      op_remove: 'Kaldır',
      mkAddChange: 'Değişiklik ekle',
      mkHeaderOpsHint: 'Ayarla o addaki tüm başlıkların yerine geçer, Ekle bir tane daha ekler, Kaldır hepsini siler. Content-Length, Transfer-Encoding ve hop-by-hop başlıkları HttpSapsan ayarlar.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding ve hop-by-hop başlıkları değiştirilemez.',
      mkMethod: 'Yöntem',
      mkMethodKeep: 'değişmez',
      mkNewPath: 'Yeni yol',
      mkNewPathPh: '/v2/users (query olmadan; boş: değişmez)',
      mkQueryOps: 'Query parametresi değişiklikleri',
      mkAddParam: 'Parametre ekle',
      bk_keep: 'Değişmez',
      bk_empty: 'Boş',
      bk_inline: 'Metin',
      bk_file: 'Dosya',
      bk_findReplace: 'Bul ve değiştir',
      mkBodyEmpty: 'Yanıtın gövdesi yok.',
      mkBodyKeep: 'Gövde olduğu gibi gider.',
      mkInlineSize: '{s} / {n}',
      mkInlineOver: '{n} üzerinde: dosya olarak kaydedin.',
      mkToFile: 'Dosya olarak kaydet',
      mkInlineHint: 'UTF-8 metin olarak gönderilir. İkili veri veya 1 MB üzeri gövdeler için dosya kullanın.',
      mkWholeHint: 'Tüm gövdenin yerine geçer. Sıkıştırılmış yanıt sıkıştırılmadan gönderilir.',
      mkBinary: 'İkili gövde, {n}',
      mkReplaceText: 'Telefondaki tüm kurallar dosyadakilerle değiştirilir ve kaldırılan kuralların gövde dosyaları silinir.',
      mkBinToText: 'Metinle değiştir',
      mkPick: 'Dosya seç',
      mkPickOther: 'Başka dosya seç',
      mkDrop: 'ya da buraya bırakın ({n} boyutuna kadar)',
      mkUploading: 'Yükleniyor: %{p}',
      mkUploadFail: 'Dosya yüklenemedi: {e}',
      mkFileTooBig: 'Dosya {n} boyutundan büyük.',
      mkNoSpace: 'Gövde dosyaları telefonda zaten {n} yer kaplıyor: önce birkaç kural silin.',
      mkFileHint: 'Telefonun depolamasından okundukça gönderilir, asla bütünüyle yüklenmez. Content-Type ve Content-Length yukarıda verilmezse dosyadan alınır.',
      mkUseFileType: 'Dosyanın türünü kullan: {type}',
      mkFileReqHint: 'İstek gövdesinin yerine telefonun depolamasından gönderilir.',
      mkFind: 'Bul',
      mkReplace: 'Şununla değiştir',
      mkRegex: 'Düzenli ifade',
      mkIgnoreCase: 'Büyük/küçük harf yok say',
      mkAddPair: 'Çift ekle',
      mkFrHint: 'Sıkıştırılmış gövdeler açılır ve sıkıştırılmadan gönderilir. {n} üzerindeki gövdeler ve akışlar (gRPC, SSE) değişmeden geçer. Düzenli ifadede $1 ilk grubu ekler.',
      mkDelay: 'Gecikme',
      mkDelayL: 'Yanıttan önce gecikme, saniye',
      mkDelayHint: '0 ile {n} sn arası. Her kural türüyle çalışır.',
      mkSave: 'Kaydet',
      mkSaved: 'Telefona kaydedildi.',
      mkRuleGone: 'Bu kural telefonda silindi. Kaydederseniz yeniden oluşturulur.',
      mkRevert: 'Değişiklikleri geri al',
      mkDelete: 'Kuralı sil',
      mkDelTitle: 'Kural silinsin mi?',
      mkDelText: '"{n}" kuralı telefondan kaldırılacak.',
      mkDelFile: 'Gövde dosyası {f} de silinir ve geri alınamaz.',
      mkDiscardTitle: 'Değişiklikler atılsın mı?',
      mkDiscardText: 'Düzenleyicideki kuralda kaydedilmemiş değişiklikler var.',
      mkDiscard: 'At',
      mkReplaceTitle: 'Tüm kurallar değiştirilsin mi?',
      mkReplaceOk: 'Değiştir',
      mkImported: 'İçe aktarılan kural: {n}.',
      mkMissing: 'Gövde dosyası yeniden seçilene kadar kapalı: {ids}.',
      mkImportBad: 'İçe aktarılamadı: {e}',
      mkErrRule: 'Kural #{n}: {e}',
      mkFromFlow: 'Bu yanıttan mock oluştur',
      mkFromReq: 'Mock oluştur',
      mkFromFlowNo: 'Mock oluşturulamadı: {e}',
      tagMock: 'Mock',
      tagRewritten: 'Yeniden yazıldı',
      tagMockTitle: '#{n} mock kuralı yanıt verdi: sunucu çağrılmadı',
      tagReqTitle: 'İstek #{n} kuralıyla yeniden yazıldı',
      tagRespTitle: 'Yanıt #{n} kuralıyla yeniden yazıldı',
      kMock: 'Mock\'lar',
      tr_request: 'istek yeniden yazıldı (#{n})',
      tr_mock: 'mock yanıt verdi (#{n})',
      tr_response: 'yanıt yeniden yazıldı (#{n})',
      tr_body: 'gövde değişti',
      tr_delay: '{d} gecikmeli',
      tr_skipped: '#{n} kuralı atlandı: {r}',
      sk_body_too_large: 'gövde değişiklik sınırını aşıyor',
      sk_body_slow: 'gövde çok yavaş geldi',
      sk_streaming: 'bir akış (gRPC, SSE)',
      sk_undecodable: 'gövde açılamadı',
      sk_file_missing: 'gövde dosyası yok',
      sk_bad_url: 'yeni URL oluşturulamadı',
      sk_client_body: 'uygulamanın gövdesi okunamadı',
      origReqMock: '#{n} kuralı değiştirmeden önceki istek',
      origRespMock: '#{n} kuralı değiştirmeden önceki yanıt',
      mkSameBody: 'değişmedi',
      mkBodyNotKept: 'değişti (orijinal saklanmaz)',
      me_name: 'ad 200 karakterden uzun',
      me_delay: 'gecikme 0 ile 60 sn arasında olmalı',
      me_status: 'durum 200 ile 599 arasında bir sayı olmalı',
      me_notHeader: '{h} bir başlık değil',
      me_headerName: 'geçersiz başlık adı {h}',
      me_locked: '{h} değiştirilemez: onu HttpSapsan ayarlar',
      me_headerValue: '{h} başlığının değerinde satır sonu veya izin verilmeyen bir karakter var',
      me_method: 'geçersiz yöntem {m}',
      me_newPath: 'yeni yol / ile başlamalı; query, boşluk, tırnak, süslü parantez, < > [ ] | \\ ^ ` ve kontrol karakteri içermemeli (% ile kodlayın)',
      me_hostInvalid: 'sunucu değil: {h}. api.example.com gibi bir ad girin, https:// ve yol olmadan; bağlantı noktası iki nokta üst üsteden sonra',
      me_pathStar: '"Şununla başlar" metni * dahil olduğu gibi karşılaştırır. Maske için "* ile maske" seçin',
      me_replaceLong: 'bir arama veya değiştirme metni 64 KB\'tan uzun',
      me_inlineTotal: 'tüm kuralların metin gövdeleri birlikte {n} MB\'tan fazla yer kaplıyor: büyük olanları dosya olarak kaydedin',
      me_queryParam: 'bir query parametresi kontrol karakteri içeriyor veya çok uzun',
      me_inline: 'metin gövdesi en fazla 1 MB olabilir: dosya kullanın',
      me_noFile: 'gövde dosyası seçilmedi',
      me_fileMissing: 'gövde dosyası yok: yeniden seçin',
      me_fileBig: 'gövde dosyası 100 MB\'tan büyük',
      me_frMock: 'mock tüm gövdeyle yanıt verir: bul ve değiştir yeniden yazma içindir',
      me_frPairs: 'bul ve değiştir için 1 ile {n} arası çift gerekir',
      me_frEmpty: 'bir "Bul" alanı boş',
      me_regex: 'geçersiz düzenli ifade: {e}',
      me_maxRules: 'en fazla {n} kural',
      me_notJson: 'JSON dosyası değil',
      ff_noResp: 'isteğin yanıtı yok',
      ff_active: 'yanıt henüz bitmedi',
      ff_cut: 'telefon gövdenin yalnızca başını sakladı, bu yüzden tamamı kopyalanamaz',
      ff_undecodable: 'yanıt gövdesi açılamadı',
      requestsN: { one: '{n} istek', other: '{n} istek' },
      shownRequestsN: { one: '{n} gösterilen istek', other: '{n} gösterilen istek' },
      navTraffic: 'Trafik',
      navColls: 'Koleksiyonlar',
      navDrafts: 'Taslaklar',
      segRequests: 'İstekler',
      tabParams: 'Parametreler',
      keysSend: 'gönder',
      closeTab: 'Sekmeyi kapat',
      closeOthers: 'Diğer sekmeleri kapat',
      changedMark: 'Değiştirildi',
      changedKept: 'Değiştirildi, özgün istek duruyor',
      changedSaved: 'Değiştirildi, kaydedilmedi',
      revert: 'Geri al',
      keptDraft: 'Taslaklarda saklandı',
      draftsHint: 'Yazdığınız veya değiştirdiğiniz istekler, tarayıcı sekmesi açık kaldıkça burada durur.',
      respEmpty: 'Yanıt, isteği gönderdikten sonra burada görünür',
      layCol: 'Alt alta',
      layRow: 'Yan yana',
      layNarrow: 'Yer yetersiz: pencereyi genişletin',
      modeEdit: 'Düzenle',
      modeView: 'Görüntüle',
      addCookie: 'Çerez ekle',
      heldNone: 'Şu anda bekletilen istek yok',
      heldOff: 'Bekletme kapalı',
      coNew: 'Yeni koleksiyon',
      coImport: 'İçe aktar',
      coExport: 'Postman için dışa aktar',
      coSearch: 'Koleksiyonlarda ara',
      coEmpty: 'Henüz koleksiyon yok',
      coEmptyHint: 'Trafikteki istekleri kaydedin veya bir Postman koleksiyon dosyasını buraya bırakın. Koleksiyonlar telefonda saklanır.',
      coNewFolder: 'Yeni klasör',
      coRename: 'Yeniden adlandır',
      coVars: 'Değişkenler',
      coVarsHint: 'İstekte {{name}} biçiminde kullanılabilir.',
      coAddVar: 'Değişken ekle',
      coVarsPick: 'İşaretlenenler “{name}” koleksiyonunun değişkenleri olur. Değerler isteklerden alındı bile.',
      coVarsNone: 'Değişkensiz',
      coVarInUrl: 'URL’de {name}',
      coVarUpdate: 'güncellenecek',
      coVarsN: 'değişken: {n}',
      coVarTaken: 'Bu ad zaten var',
      coExportTitle: 'Değerler de dışa aktarılsın mı?',
      coExportText: 'Değişkenlerde token ve anahtar olabilir. İsteklerin içinde yazılı olanlar dosyaya olduğu gibi girer.',
      coExportWith: 'Değerlerle',
      coCreate: 'Oluştur',
      coDelQ: '“{c}” silinsin mi?',
      coDelColl: 'Koleksiyon telefondan silinir: {n}. Bu geri alınamaz.',
      coDelItem: 'İçindeki her şeyle birlikte telefondaki koleksiyondan silinir. Bu geri alınamaz.',
      coImported: '“{c}” içe aktarıldı: {n}',
      coFailed: 'Telefon reddetti: {e}',
      coSaveTo: 'Koleksiyona kaydet',
      coSaveTitle: 'Koleksiyona kaydet',
      coReqName: 'İstek adı',
      coWhich: 'Koleksiyon',
      coNewOpt: 'Yeni koleksiyon…',
      coAdded: '“{c}” koleksiyonuna eklendi: {n}',
      coSame: 'zaten vardı: {n}',
      coNoBody: 'gövdesi eksik: {n}',
      coNothing: 'Burada kaydedilecek HTTP isteği yok',
      coSaved: 'Kaydedildi',
      coAuth: 'Yetkilendirme: {a}',
      coNoValue: 'Değeri yok: {v}. Koleksiyon değişkenlerinde belirleyin.',
      coErrTooMany: 'En fazla {n} koleksiyon olabilir. Önce birini silin.',
      coErrTooLarge: 'Bir koleksiyon en fazla {n} MB olabilir.',
      coErrTooManyItems: 'Bir koleksiyonda en fazla {n} klasör ve istek olabilir.',
      coErrGone: 'Koleksiyon artık yok.',
      coErrItemGone: 'Bu öğe artık koleksiyonda yok.',
      coErrVarName: 'Adda süslü ayraç olamaz',
      coErrFormat: 'v2.1 veya v2.0 biçiminde bir Postman koleksiyonu değil.',
      coErrComplex: 'Koleksiyon dosyası bozuk veya fazla karmaşık.',
      coErrStorage: 'Telefonun depolama alanına yazılamadı. Boş yer olup olmadığını kontrol edin.',
      coErrNotJson: 'Koleksiyon dosyası değil (JSON bekleniyor).',
      coVarDelText: 'Onsuz gönderilmeyecek istekler: {n}',
      coChanged: 'Telefondaki istek değiştirilsin mi?',
      coChangedText: 'Bu sekme onu okuduktan sonra değiştirildi. Kaydederseniz yerini bu sekmedeki içerik alır.',
      coFiles: 'Dosyalar Postman koleksiyonunda saklanmaz: göndermeden önce yeniden seçin.',
      navFinds: 'Bulgular',
      navSteps: 'Adımlar',
      stepsEmptyText: 'Telefonda Genel bakış’ta ekran görüntülerini açın, Başlat’a basın ve uygulamayı kullanın. Her adım, o andaki ekranı ve istekleri gösterir.',
      stepsEmptyTitle: 'Henüz adım yok',
      stepN: 'Adım {n}',
      stepBefore: 'Önce',
      stepAfter: 'Sonra',
      stepBackgroundN: 'Arka planda: {n}',
      pictureProtected: 'Uygulama bu ekranın kaydedilmesine izin vermiyor',
      pictureHidden: 'Uygulama ekranda değildi',
      pictureStopped: 'Ekran kaydı zaten bitmişti',
      pictureGone: 'Yer açmak için silindi',
      stepOnScreen: 'Ekranda ne vardı',
      stepsSelectedN: 'Seçilen: {n}',
      stepsSelectAll: 'Tümünü seç',
      stepsDeleteTitle: { one: '{n} adım silinsin mi?', other: '{n} adım silinsin mi?' },
      stepsDeleteText: 'Görüntüler de silinir. İstekler listede kalır.',
      report: 'Rapor',
      reportReview: 'Bu görüntülerdeki her şey rapora girer. Başkalarının görmemesi gerekenlerin üzerini kapatın ya da görüntüyü çıkarın.',
      reportHide: 'Token ve parolaları gizle',
      reportHideOn: 'İsteklerdeki adlar, adresler ve diğer kişisel veriler olduğu gibi kalır.',
      reportHideOff: 'Raporu açan herkes token ve parolaları görür ve hesaba girebilir.',
      reportBodies: 'İstek ve yanıt gövdeleri',
      reportPaint: 'Üzerini kapat',
      reportTakeOut: 'Görüntüyü çıkar',
      reportPutBack: 'Geri koy',
      reportTakenOut: 'Görüntü çıkarıldı',
      reportSave: 'Kaydet',
      reportHidden: 'gizlendi',
      reportMessages: 'Mesajlar',
      goBack: 'Önceki',
      goOn: 'Sonraki',
      reportCut: 'Yalnızca başı gösteriliyor, toplam {size}',
      reportNoteHidden: 'Token’lar, parolalar ve çerezler gizlendi. Aynı numara aynı değeri gösterir.',
      reportNoteTime: 'Görüntüler ve istekler yalnızca zamana göre eşleştirildi: onları tam olarak bu ekranın gönderdiği kesin değildir.',
      choose: 'Seç',
      undo: 'Geri al',
      done: 'Bitti',
      reportPaintHint: 'Başkalarının görmemesi gereken yerin üzerine bir dikdörtgen çizin.',
      reportTooBig: 'Rapor çok büyük. Daha az adım seçin.',
      findingsOff: 'Bulgu arama, uygulamanın ayarlarında kapalı.',
      findings: 'Güvenlik bulguları',
      findingsNone: 'Hiçbir şey bulunamadı',
      findingsNoneText: 'Yakalanan isteklerdeki sızıntılar ve zayıf noktalar burada görünecek.',
      findingsSaveFalse: 'Yanlışları dosyaya kaydet',
      findingsNoFalse: 'Henüz yanlış olarak işaretlenen bulgu yok',
      findingsOpen: 'Açık',
      findingsConfirmed: 'Doğrulanan',
      findingsNoOpen: 'Açık bulgu yok',
      findingsNoOpenText: 'Yeniler burada görünür.',
      findingsNoConfirmed: 'Henüz doğrulanmış bulgu yok',
      findingsNoConfirmedText: 'Sorun gerçekse bulguyu açın ve “Doğrulandı”ya dokunun.',
      findingsNoFalseText: 'Sorun yoksa bulguyu açın ve “Yanlış”a dokunun.',
      findingCheck: 'kontrol et',
      findingConfirmed: 'Doğrulandı',
      findingFalse: 'Yanlış',
      findingsFalse: 'Yanlış',
      findingWhy: 'Neden önemli',
      endpointsN: 'Uç noktalar ({n})',
      findingFix: 'Nasıl düzeltilir',
      findingRequests: 'Bu bulgunun olduğu istekler',
      findingSave: 'Kaydet',
      findingSaved: 'Kaydedildi',
      findingSavedText: 'İsteğiyle birlikte kaydedildi. Trafiği silseniz bile “Kaydedilen bulgular” içinde kalır.',
      findingsSaved: 'Kaydedilen bulgular',
      findingUnsaveTitle: 'Kaydedilen bulgu silinsin mi?',
      findingUnsaveText: 'Onunla kaydedilen istekler de silinir.',
      findingsSavedNone: 'Kaydedilen bulgu yok',
      findingsSavedNoneText: 'Bir bulguyu açın ve “Kaydet”e dokunun. İsteği, ana makinesi veya uygulaması silinse bile burada kalır.',
      findingRequestHeader: 'İstek başlığı',
      findingResponseHeader: 'Yanıt başlığı',
      riskHigh: 'Yüksek',
      riskMedium: 'Orta',
      riskLow: 'Düşük',
      findingsHigh: 'Yüksek',
      findingsMedium: 'Orta',
      findingsLow: 'Düşük',
      bodyHint: 'İstek gövdesi',
      mockResponseBodyHint: 'Yanıt gövdesi',
      showValue: 'Değeri göster',
      hideValue: 'Değeri gizle',
      fdSecretSent: 'Uygulama gizli anahtar gönderiyor: {name}',
      fdSecretAnswer: 'Yanıtta gizli anahtar: {name}',
      fdSecretWhy: 'Bu trafiği gören herkes anahtarı alıp hizmet adına işlem yapabilir: verilerini okuyabilir veya parasını harcayabilir.',
      fdSecretFix: 'Anahtarı iptal edin, yenisini oluşturun ve yalnızca sunucuda tutun.',
      fdTokenElsewhere: '{host} jetonu başka bir siteye gidiyor',
      fdTokenElsewhereWhy: 'Jetonu alan kişi kullanıcı olarak giriş yapabilir.',
      fdTokenElsewhereFix: 'Jetonu yalnızca onu veren sunucuya gönderin.',
      fdPasswordUrl: 'URL\'de parola',
      fdPasswordUrlWhy: 'URL\'ler sunucu günlüklerinde kalır, parola da onlarla birlikte.',
      fdPasswordUrlFix: 'Parolayı POST isteğinin gövdesinde gönderin.',
      fdTokenUrl: 'URL\'de erişim jetonu',
      fdTokenUrlWhy: 'URL\'ler günlüklerde ve geçmişte kalır. Orada okuyan kişi hesaba girer.',
      fdTokenUrlFix: 'Jetonu Authorization başlığında gönderin.',
      fdCleartextLogin: 'Şifrelenmemiş giriş',
      fdCleartextLoginWhy: 'Aynı Wi-Fi ağındaki herkes parolayı veya oturumu görür ve kullanıcı olarak giriş yapabilir.',
      fdCleartext: 'Şifrelenmemiş istekler',
      fdCleartextWhy: 'Aynı Wi-Fi ağındaki herkes bunları okuyup değiştirebilir.',
      fdPersonalClear: 'Şifrelenmemiş kişisel veriler',
      fdPersonalClearWhy: 'Aynı Wi-Fi ağındaki herkes kullanıcının telefonunu, adını veya doğum tarihini okuyabilir.',
      fdCleartextFix: 'HTTPS\'ye geçin ve uygulamada düz HTTP\'yi kapatın.',
      fdJwtUnsigned: 'İmzasız jeton',
      fdJwtGuessable: 'Kolay tahmin edilen anahtarlı jeton: {key}',
      fdJwtForgeWhy: 'Herkes herhangi bir kullanıcı için böyle bir jeton oluşturup giriş yapabilir.',
      fdJwtForgeFix: 'Jetonları uzun ve rastgele bir anahtarla imzalayın, imzasız olanları reddedin.',
      fdJwtLong: { one: 'Jeton {n} gün geçerli', other: 'Jeton {n} gün geçerli' },
      fdJwtForever: 'Jetonun süresi hiç dolmuyor',
      fdJwtLongWhy: 'Çalınan bir jeton bu süre boyunca çalışmaya devam eder.',
      fdJwtLongFix: 'Jetonları dakikalar veya saatler için verin ve refresh token ile yenileyin.',
      fdPasswordAnswer: 'Yanıtta parola',
      fdPasswordAnswerWhy: 'Sunucu parolayı asla geri göndermemeli, özet olarak bile: özet kırılabilir.',
      fdPasswordAnswerFix: 'Bu alanı yanıttan kaldırın.',
      fdClientTrusted: '“{field}” değerini uygulama belirliyor',
      fdClientTrustedWhy: 'Sunucu buna inanırsa herkes kendi değerini koyabilir. İstekte değiştirin ve sunucunun ne yaptığına bakın.',
      fdClientTrustedFix: 'Değeri sunucuda hesaplayın ve geleni yok sayın.',
      fdObjectId: 'Numarayla erişim: {name}',
      fdObjectIdWhy: 'Sunucu sahibini kontrol etmezse başka bir numara başkasının verilerini açar. Kendi iki hesabınızla deneyin.',
      fdObjectIdFix: 'Kaydın kullanıcıya ait olduğunu sunucuda kontrol edin.',
      fdSharedLogin: 'Herkes için tek giriş: {login}',
      fdSharedLoginWhy: 'Uygulama kendi adına giriş yapıyor. Herkes bu parolayı uygulamadan çıkarıp sunucuyu onun adına kullanabilir.',
      fdSharedLoginFix: 'Parolayı uygulamadan kaldırın, sunucuda değiştirin ve her kullanıcıya ayrı erişim verin.',
      fdUrlPhone: 'URL\'de telefon numarası',
      fdUrlEmail: 'URL\'de e-posta adresi',
      fdUrlPersonWhy: 'URL\'ler sunucu ve proxy günlüklerinde kalır, başka bir numara veya adres yazmak kolaydır. Sunucunun ne yanıt verdiğini kendi iki hesabınızla kontrol edin.',
      fdUrlPersonFix: 'Bunu istek gövdesinde gönderin ve kimin sorduğunu sunucuda kontrol edin.',
      fdLookupPhone: 'Telefon numarasıyla kişi arama',
      fdLookupEmail: 'E-postayla kişi arama',
      fdLookupWhy: 'Sunucu her numaraya veya adrese yanıt veriyorsa başkalarının verileri denenerek toplanabilir. Kendi iki hesabınızla deneyin.',
      fdLookupFix: 'Yalnızca giriş yapan kullanıcının verilerini döndürün.',
      fdServerError: 'Hata iç ayrıntıları gösteriyor: {what}',
      fdServerErrorWhy: 'Kodun ve veritabanının nasıl kurulduğu görünür, bu da saldırıyı kolaylaştırır.',
      fdServerErrorFix: 'Genel bir iletiyle yanıt verin, ayrıntıları sunucu günlüğünde tutun.',
      fdDatabase: 'Parolasıyla birlikte veritabanı adresi',
      fdDatabaseWhy: 'Veritabanı internete açıksa bunu gören herkes giriş yapıp her şeyi okuyabilir veya değiştirebilir.',
      fdDatabaseFix: 'Parolayı değiştirin, adresi yalnızca sunucuda tutun ve veritabanını dış bağlantılara kapatın.',
      fdServerFile: 'Sunucu kendi dosyasını veriyor: {what}',
      fdServerFileWhy: 'Sunucunun dosyaları kullanıcılar için değildir. Böyle bir dosya çoğu zaman, parolalar dahil başka dosyaların da okunabildiğini gösterir.',
      fdServerFileFix: 'Dosya yollarını uygulamanın gönderdiklerinden oluşturmayın ve kodun metin olarak gönderilmeyip çalıştırıldığını kontrol edin.',
      fdJavaObject: 'Uygulama bir Java nesnesi gönderiyor',
      fdJavaObjectWhy: 'Sunucu onu denetlemeden açarsa, değiştirilmiş bir nesne başkasının kodunu çalıştırmasına yol açabilir.',
      fdJavaObjectFix: 'JSON gibi düz veri gönderin. Java nesneleri gerekiyorsa yalnızca bilinen sınıflara izin verin.',
      fdInternal: 'Yanıtta iç adres',
      fdInternalWhy: 'Sunucunun arkasındaki ağın nasıl kurulduğu görünür.',
      fdInternalFix: 'Yalnızca genel adresleri verin.',
      fdVersion: 'Sunucu sürümünü söylüyor: {version}',
      fdVersionWhy: 'Bu sürümün bilinen açıklarını bulmak kolaydır.',
      fdVersionFix: 'Sürümü sunucu ayarlarında gizleyin.',
      fdCard: 'Yanıtta tam kart numarası',
      fdCardWhy: 'Yanıtı alan kişi kart numarasını da alır.',
      fdCardFix: 'Yalnızca son dört haneyi gönderin.',
      fdTrackerEmail: 'E-posta adresi analize gidiyor',
      fdTrackerPhone: 'Telefon numarası analize gidiyor',
      fdTrackerLocation: 'Konum analize gidiyor',
      fdTrackerIban: 'Banka hesap numarası analize gidiyor',
      fdTrackerWhy: 'Başka bir şirket, çoğu zaman kullanıcının haberi olmadan kişisel verilerini alır.',
      fdTrackerFix: 'Göndermeyin veya yerine rastgele bir kimlik kullanın.',
      secRulesTitle: 'Güvenlik kuralları',
      secRulesNone: 'Henüz kural yok',
      rulesBuiltin: 'Yerleşik kurallar',
      rulesBuiltinNote: 'Analiz bu kurallara göre çalışır. Düzenlenemez, ama her biri kapatılabilir ya da kendi kuralınıza temel olabilir.',
      ruleNotReported: 'Düşük düzey: siz açana kadar kapalı.',
      rulesSearchHint: 'Ad, id, kalıp veya alan',
      ruleDeleted: 'Kural silindi',
      copyIt: 'Kopyala',
      ruleMakeOwn: 'Bundan kendi kuralımı oluştur',
      rulesNoneText: 'Trafiği kendi kalıplarınla denetlemek için bir kural ekle ya da paylaşılan bir seti içe aktar.',
      ruleAdd: 'Kural ekle',
      ruleTitleLabel: 'Bulgu başlığı',
      ruleLevel: 'Düzey',
      rulePatternKind: 'Eşleşme',
      ruleContains: 'İçerir',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Büyük/küçük harf yok say',
      ruleWhere: 'Nerede aranacak',
      ruleWhereHint: 'Her yerde aramak için boş bırakın.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'İstek başlıkları',
      ruleWhereReqBody: 'İstek gövdesi',
      ruleWhereRespHeader: 'Yanıt başlıkları',
      ruleWhereRespBody: 'Yanıt gövdesi',
      ruleHost: 'Host (isteğe bağlı)',
      ruleMethod: 'Metot (isteğe bağlı)',
      ruleWhyLabel: 'Neden önemli (isteğe bağlı)',
      ruleFixLabel: 'Nasıl düzeltilir (isteğe bağlı)',
      ruleDelete: 'Sil',
      ruleNeedsPattern: 'Kural için başlık ve kalıp gerekir',
      rulesMine: 'Kurallarım',
      rulesOnN: 'Açık ({n})',
      rulesOffN: 'Kapalı ({n})',
      rulesCount: '{n} kuraldan {on} açık',
      rulesShown: '{n} / {all}',
      rulesMoreN: 'Daha fazla göster ({n})',
      rulesSort: 'Sırala',
      rulesSortId: 'Numaraya göre',
      rulesSortName: 'Ada göre',
      rulesSortLevel: 'Önce yüksek düzey',
      ruleBasedOn: '{id} temelinde',
      ruleBasedOnText: 'Denetim, koşullarıyla birlikte yerleşik kuraldakiyle aynıdır. Başlık, düzey, ana makine, yöntem ve aşağıdaki listeler sizindir.',
      ruleWordsHint: 'Virgülle ayrılır. Boşsa yerleşik kuraldaki gibi.',
      ruleNeedsTitle: 'Kural için başlık gerekir',
      ruleBuiltinOn: '{id} hâlâ açık ve aynısını bulacak',
      ruleTurnOff: 'Kapat',
      rulesImport: 'İçe aktar',
      rulesExport: 'Dışa aktar',
      rulesBadFile: 'Bu dosya bir kural listesi değil',
      rulesNoNew: 'Yeni kural yok',
      rulesImported: { one: '{n} kural eklendi', other: '{n} kural eklendi' },
      allHostsN: 'Tümü ({n})',
      noMatches: 'Eşleşme yok',
      regexGroupUnclosed: '( parantezi kapatılmamış',
      regexGroupUnopened: 'Fazladan ) parantezi',
      regexClassUnclosed: '[ parantezi kapatılmamış',
      regexNothingToRepeat: 'Öncesinde yinelenecek bir şey yok',
      regexLookAround: '(?=…), (?!…) ve (?<=…) desteklenmez',
      regexBackReference: '\\1 gibi grup başvuruları desteklenmez',
      regexEscape: '\\ işaretinden sonra bilinmeyen dizi',
      regexTooBig: 'Kalıp çok büyük',
      regexBad: 'Regex hatası: {reason}',
      regexAt: '{what}, {n}. karakter',
    },
    id: {
      loginTitle: 'Mode desktop',
      loginText: 'Masukkan kode 6 digit dari HttpSapsan di ponsel (Setelan → Mode desktop).',
      codeLabel: 'Kode',
      signIn: 'Masuk',
      codeLen: 'Kode terdiri dari 6 digit.',
      wrongCode: 'Kode salah. Sisa percobaan: {n}.',
      wrongCodeNoN: 'Kode salah.',
      rotated: 'Kode diganti setelah terlalu banyak percobaan yang salah. Ambil kode baru dari ponsel.',
      sessionEnded: 'Sesi telah berakhir. Masukkan kode dari ponsel untuk masuk lagi.',
      tooMany: 'Terlalu banyak percobaan. Tunggu sebentar lalu coba lagi.',
      loginFailed: 'Gagal masuk (HTTP {n}).',
      noConn: 'Tidak ada koneksi ke ponsel',
      connecting: 'Menghubungkan…',
      capturing: 'Sedang menangkap',
      stopped: 'Penangkapan dihentikan',
      paused: 'Pembaruan dijeda',
      liveTitle: 'Langsung: daftar diperbarui saat permintaan terjadi',
      logout: 'Keluar',
      exportBtn: 'Ekspor',
      exportHar: 'Ekspor HAR',
      harAll: 'Semua permintaan ({n})',
      harFiltered: 'Terfilter ({n})',
      harPreparing: 'Menyiapkan HAR…',
      harFailed: 'Ekspor HAR gagal',
      postmanNode: 'Ekspor ke Postman…',
      postmanTitle: 'Ekspor ke Postman',
      postmanName: 'Nama koleksi',
      postmanPerEp: 'Satu permintaan per endpoint',
      postmanPerEpHint: 'Endpoint adalah metode dan jalur yang sama; panggilan terakhir disimpan, dengan responsnya sebagai contoh.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'Semua permintaan',
      postmanFilteredWhat: 'Permintaan terfilter',
      postmanPreparing: 'Menyiapkan koleksi Postman…',
      postmanFailed: 'Ekspor ke Postman gagal',
      exportAction: 'Ekspor',
      cancel: 'Batal',
      theme_phone: 'Tema: seperti di ponsel',
      theme_auto: 'Tema: sistem',
      theme_light: 'Tema: terang',
      theme_dark: 'Tema: gelap',
      theme_warm: 'Tema: gelap hangat',
      theme_dracula: 'Tema: Dracula',
      appearance: 'Tampilan: tema dan bahasa',
      themeHead: 'Tema',
      themePhone: 'Seperti di ponsel',
      themeAuto: 'Sistem',
      themeLight: 'Terang',
      themeDark: 'Gelap',
      themeWarm: 'Gelap hangat',
      themeDracula: 'Dracula',
      langHead: 'Bahasa',
      langAuto: 'Bahasa browser',
      searchPh: 'Filter: metode, host, jalur, status, aplikasi…',
      app: 'Aplikasi',
      noApp: 'Aplikasi tak dikenal',
      sentApp: 'Dikirim dari HttpSapsan',
      treeTitle: 'Aplikasi',
      treeSearch: 'Cari aplikasi, host, atau endpoint',
      treeCollapse: 'Ciutkan semua',
      treeExpandAll: 'Luaskan semua',
      treeNothing: 'Tidak ditemukan',
      treeWaiting: 'Aplikasi muncul di sini beserta lalu lintasnya',
      treeFilter: 'Tampilkan hanya ini',
      treeUnfilter: 'Tampilkan semua',
      treeExpand: 'Luaskan',
      treeFold: 'Ciutkan',
      copyName: 'Salin nama',
      treeResize: 'Seret untuk mengubah lebar pohon',
      moreActions: 'Tindakan lainnya',
      selectedN: '{n} dipilih',
      selectedWhat: 'Permintaan terpilih',
      clearBtn: 'Hapus semua permintaan',
      deleteShown: 'Hapus yang tampil ({n})',
      deleteShownQ: 'Hapus {n}?',
      clearTitle: 'Hapus semua permintaan?',
      clearConfirm: 'Permintaan juga akan hilang di ponsel. Permintaan yang disematkan tetap ada.',
      clearAction: 'Hapus',
      cleared: 'Dihapus',
      clearFailed: 'Tidak dapat menghapus (HTTP {n}).',
      deleteTitle: 'Hapus permintaan?',
      deleteConfirm: '{n} akan dihapus di sini dan di ponsel.',
      deleteAction: 'Hapus',
      deleteOne: 'Hapus',
      deleteN: 'Hapus ({n})',
      deleted: 'Dihapus',
      deletedN: 'Dihapus: {n}',
      deleteFailed: 'Tidak dapat menghapus (HTTP {n}).',
      wrapTitle: 'Bungkus baris panjang',
      indentN: 'Indentasi {n}',
      indentTitle: 'Indentasi JSON: 2 atau 4 spasi',
      highlightAll: 'Sorot semua',
      graphqlQuery: 'Kueri GraphQL',
      onlyDecrypted: 'Hanya yang didekripsi',
      errors: 'Error',
      reset: 'Reset',
      resetFilters: 'Reset filter',
      shownOf: '{a} dari {b}',
      colApp: 'Aplikasi',
      colMethod: 'Metode',
      colStatus: 'Status',
      colSize: 'Ukuran',
      pinned: 'Disematkan',
      allRequests: 'Semua permintaan',
      waiting: 'Menunggu lalu lintas…',
      waitingHint: 'Mulai penangkapan di HttpSapsan pada ponsel: permintaan akan muncul di sini secara langsung.',
      noMatch: 'Tidak ada yang cocok dengan filter',
      noMatchHint: '{n} permintaan disembunyikan oleh filter.',
      newAbove: '↑ {n} baru',
      notDecrypted: 'Tidak didekripsi',
      metaOnly: 'Hanya metadata',
      certRejectedPinned: 'Aplikasi menolak sertifikat HttpSapsan{r} meskipun sertifikat ada di penyimpanan sistem: kemungkinan besar aplikasi menerapkan pinning sertifikat. Kini host diteruskan tanpa dekripsi, hanya metadata.',
      handshakeDropped: 'Aplikasi menutup koneksi saat handshake TLS{r} tanpa menolak sertifikat. Browser sering membatalkan permintaan dengan cara ini; jika aplikasi terus melakukannya di host ini, host akan diteruskan tanpa dekripsi.',
      certRejected: 'Aplikasi tidak memercayai sertifikat HttpSapsan{r} di penyimpanan pengguna. Sejak Android 7 sebagian besar aplikasi hanya memercayai sertifikat sistem kecuali mengizinkan sertifikat pengguna; sebagian juga menerapkan pinning. Kini host diteruskan tanpa dekripsi, hanya metadata.',
      certRejectedMissing: 'Aplikasi menolak sertifikat HttpSapsan{r}: sertifikat belum diinstal di ponsel, jadi tidak ada aplikasi yang memercayainya. Instal dari HttpSapsan di ponsel. Kini host diteruskan tanpa dekripsi, hanya metadata.',
      errUnreachable: 'Tidak dapat menjangkau server:{r}',
      errUpstream: 'Error koneksi ke server:{r}',
      errTimeout: 'Waktu koneksi habis',
      icClientGone: "Aplikasi berhenti menunggu saat permintaan ditahan; permintaan tidak dikirim",
      icRepeatAborted: "Dibatalkan oleh HttpSapsan: permintaan yang sama baru saja dibatalkan",
      icStoppedBefore: "Penangkapan berhenti sebelum permintaan sempat ditahan; permintaan tidak dikirim",
      icAborted: "Dibatalkan oleh penahanan HttpSapsan: permintaan tidak dikirim",
      icStoppedHeld: "Penangkapan berhenti saat permintaan ditahan; permintaan tidak dikirim",
      unitB: 'B',
      unitKB: 'KB',
      unitMB: 'MB',
      unitMs: 'md',
      unitS: 'dtk',
      tcpConn: 'Koneksi TCP',
      errShort: 'ERR',
      selectHint: 'Pilih permintaan untuk melihat detailnya',
      keysSelect: 'pilih',
      keysOpen: 'buka',
      keysSearch: 'cari',
      tabRequest: 'Permintaan',
      tabResponse: 'Respons',
      tabFrames: 'Frame',
      copyUrl: 'Salin URL',
      copyCurl: 'Salin sebagai cURL',
      exportOne: 'Ekspor HAR',
      close: 'Tutup',
      gone: 'Permintaan ini sudah tidak ada di ponsel.',
      unavailable: 'Tidak tersedia: HttpSapsan di ponsel belum mendukung fitur ini. Perbarui aplikasinya.',
      loadFailed: 'Tidak dapat memuat: {e}',
      loading: 'Memuat…',
      connection: 'Koneksi',
      noTls: 'tanpa TLS',
      clientAddr: 'Klien {a}',
      serverAddr: 'Server {a}',
      kTiming: 'Waktu',
      timeSend: 'Mengirim',
      timeWait: 'Menunggu',
      timeReceive: 'Menerima',
      connReused: 'Koneksi sudah terbuka',
      started: 'Dimulai',
      duration: 'Durasi',
      sentBytes: 'Dikirim: {n} B',
      receivedBytes: 'Diterima: {n} B',
      error: 'Error',
      pinnedYes: 'Disematkan',
      st_active: 'Berlangsung',
      st_done: 'Selesai',
      st_error: 'Error',
      c1xx: 'Informasi',
      c2xx: 'Berhasil',
      c3xx: 'Pengalihan',
      c4xx: 'Error klien',
      c5xx: 'Error server',
      requestLine: 'Baris permintaan',
      query: 'Parameter kueri',
      headers: 'Header',
      cookies: 'Cookies',
      body: 'Body',
      noHeaders: 'Tidak ada header',
      noResponse: 'Belum ada respons',
      ndTunnel: 'Koneksi TLS ini diteruskan tanpa dekripsi, jadi header dan body-nya tidak terlihat, hanya metadata. Biasanya aplikasi tidak memercayai sertifikat pengguna; aplikasi juga mungkin menerapkan pinning sertifikat, atau host ada di daftar pengecualian.',
      ndTunnelPinned: 'Koneksi TLS ini diteruskan tanpa dekripsi, jadi header dan body-nya tidak terlihat, hanya metadata. Sertifikat ada di penyimpanan sistem, jadi kemungkinan besar aplikasi menerapkan pinning sertifikat, atau host ada di daftar pengecualian.',
      ndTunnelMissing: 'Koneksi TLS ini diteruskan tanpa dekripsi, jadi header dan body-nya tidak terlihat, hanya metadata. Sertifikat HttpSapsan belum diinstal di ponsel, jadi aplikasi tidak memercayainya; host juga mungkin ada di daftar pengecualian.',
      ndTls: 'Koneksi berhasil didekripsi, tetapi tidak membawa HTTP, jadi tidak ada header yang dapat ditampilkan.',
      ndTcp: 'Ini koneksi TCP biasa, bukan HTTP: hanya ukurannya yang dicatat.',
      m_format: 'Format',
      m_tree: 'Pohon',
      m_text: 'Teks',
      m_hex: 'Hex',
      m_image: 'Gambar',
      m_proto: 'Protobuf',
      pbGuessed: 'Content-Type tidak menyebut protobuf: body dibaca sebagai protobuf karena dapat diurai sebagai protobuf.',
      pbNoSchema: 'Tanpa skema: hanya nomor field dan wire type.',
      pbMessage: 'Pesan {n}',
      pbFields: '{n} field',
      pbTrailers: 'Trailer',
      pbCompressed: 'terkompresi, tidak dapat diekstrak',
      pbFlag: 'protobuf',
      growing: 'masih diterima',
      growingTitle: 'Respons masih diterima: {n} sejauh ini. Muat ulang untuk melihat sisanya.',
      refreshBody: 'Muat ulang',
      decoded: 'didekode',
      truncated: 'terpotong',
      decodedTitle: 'Didekompresi dari Content-Encoding',
      truncatedTitle: 'Ponsel hanya menyimpan bagian awal body ini',
      emptyBody: 'Body kosong',
      searchBody: 'Cari di body',
      prevMatch: 'Hasil sebelumnya (Shift+Enter)',
      nextMatch: 'Hasil berikutnya (Enter)',
      hitsMore: '{n} lagi tidak ditampilkan',
      copyBody: 'Salin body',
      m_parts: 'Bagian',
      saveBody: 'Simpan body sebagai file',
      savePart: 'Simpan bagian ini',
      saveTrunc: 'Hanya bagian awal yang tersimpan: ponsel menyimpan sebagian body ini',
      noParts: 'Bagian-bagian body multipart ini tidak ditemukan',
      moreBytes: '… {n} byte lagi',
      moreItems: '… {n} lagi',
      bigPlain: 'Body berukuran besar, jadi ditampilkan tanpa penyorotan.',
      imageFailed: 'Tidak dapat menampilkan gambar',
      items: '{n} item',
      keys: '{n} kunci',
      frames: 'Frame: {n}',
      lastFrames: 'menampilkan {n} terakhir',
      noFrames: 'Belum ada frame',
      copied: 'Disalin',
      curlBodyFile: 'cURL disalin. Simpan body biner secara terpisah sebagai body.bin',
      copyFailed: 'Tidak dapat menyalin',
      curlNone: 'Tidak ada cURL untuk permintaan ini',
      newRequest: 'Permintaan baru',
      paneDetails: 'Detail',
      noDrafts: 'Tidak ada draf',
      replay: 'Ulangi',
      replayTitle: 'Kirim ulang permintaan ini tanpa perubahan',
      clone: 'Duplikat',
      copyPrefix: 'Salinan',
      closeDraft: 'Tutup draf',
      tooManyDrafts: 'Hapus dulu permintaan yang tidak diperlukan di "Draf" (maksimal 50).',
      methodLabel: 'Metode',
      customMethod: 'Lainnya…',
      methodPh: 'METODE',
      send: 'Kirim',
      sending: 'Mengirim…',
      sentAs: 'Terkirim, permintaan #{n}',
      openSent: 'Buka',
      http1Only: 'Hanya HTTP/1.1',
      http1Title: 'Jangan tawarkan HTTP/2 ke server',
      addParam: 'Tambah parameter',
      addHeader: 'Tambah header',
      addField: 'Tambah field',
      hName: 'Nama',
      hValue: 'Nilai',
      hKey: 'Kunci',
      hOn: 'Kirim header ini',
      remove: 'Hapus',
      b_none: 'Tidak ada',
      b_text: 'Teks',
      b_json: 'JSON',
      b_form: 'Formulir',
      noBody: 'Permintaan tidak memiliki body',
      formatJson: 'Format',
      jsonError: 'JSON tidak valid: {e}',
      jsonJump: ' (klik untuk menuju ke sana)',
      noCt: 'Tidak ada header Content-Type.',
      addCt: 'Tambahkan {v}',
      binBody: 'Body biner, {n} byte (tidak dapat diedit)',
      binSent: 'Dikirim apa adanya.',
      dropBody: 'Hapus body',
      b_mp: 'Formulir (multipart)',
      pickFile: 'Pilih file',
      pickFileTitle: 'Kirim file sebagai body; file juga bisa diseret ke sini',
      fileTooBig: 'File terlalu besar: batasnya {n}.',
      fileReadErr: 'Tidak dapat membaca file.',
      fileBody: 'File {f}, {n} byte',
      asText: 'Edit sebagai teks',
      addTextField: 'Tambah field teks',
      addFileField: 'Tambah field file',
      replaceFile: 'Ganti',
      noFileName: 'tanpa nama file',
      mpAuto: 'Header Content-Type dengan boundary diatur otomatis.',
      mpEmpty: 'Belum ada field. Tambahkan field teks atau file, atau seret file ke sini.',
      lostBody: 'Body ({n} byte) terlalu besar untuk dipertahankan setelah halaman dimuat ulang.',
      bodyTrunc: 'Ponsel hanya menyimpan bagian awal body yang ditangkap: body dikirim dalam keadaan terpotong.',
      crlf: 'CRLF',
      crlfTitle: 'Kirim jeda baris sebagai \\r\\n (diperlukan multipart)',
      hostDiff: 'Header Host ({h}) berbeda dengan host di URL ({u}).',
      clAuto: 'Content-Length diatur oleh ponsel berdasarkan body.',
      hasCtrl: 'Berisi karakter tak terlihat atau pengubah arah:',
      badMethod: 'Metode hanya boleh berisi huruf Latin.',
      badUrl: 'URL harus diawali http:// atau https:// dan menyebut host.',
      badUrlSpace: 'URL berisi spasi atau karakter kontrol. Enkode karakter tersebut: spasi adalah %20.',
      badHost: 'Alamat tidak valid: periksa host dan port.',
      varsNeedColl: 'Variabel dalam kurung kurawal ganda hanya berfungsi di permintaan dalam koleksi.',
      hostH2: 'Lewat HTTP/2, ponsel mengambil host dari URL (:authority), jadi header Host ini tidak dikirim. Centang "Hanya HTTP/1.1" untuk mengirimnya.',
      sendFailed: 'Tidak dapat mengirim: {e}',
      sendBad: 'Ponsel menolak permintaan: periksa metode dan URL.',
      sendTooBig: 'Permintaan terlalu besar (lebih dari 48 MB).',
      sendForbidden: 'Ditolak (HTTP 403): buka halaman ini di alamat yang ditampilkan HttpSapsan.',
      sendHttp: 'Tidak dapat mengirim (HTTP {n}).',
      replaying: 'Mengirim…',
      sentChip: 'Terkirim',
      typeAll: 'Semua',
      ft_text: 'Teks',
      ft_image: 'Gambar',
      ft_media: 'Media',
      ft_binary: 'Biner',
      colType: 'Jenis',
      kServer: 'Server',
      tlsYes: 'ya',
      // Intercept (held requests).
      icInd: { other: 'Intersepsi: {n} ditahan' },
      auto_forward: 'teruskan tanpa diubah',
      auto_synthetic: 'tolak dengan 502',
      auto_abort: 'tutup koneksi',
      heldHead: 'Ditahan',
      heldHint: 'Klik permintaan untuk mengubahnya sebelum dikirim',
      notifyBtn: 'Notifikasi',
      notifyTitle: 'Tampilkan notifikasi sistem saat permintaan ditahan ketika tab ini di latar belakang',
      notifyGranted: 'Notifikasi aktif.',
      notifyDenied: 'Notifikasi untuk halaman ini diblokir di pengaturan browser.',
      rulesBtn: 'Aturan',
      rulesTitle: 'Aturan intersepsi (hanya baca: diubah di ponsel)',
      forwardAll: 'Teruskan semua',
      forwardAllTitle: 'Kirim semua permintaan yang ditahan tanpa diubah',
      heldForward: 'Teruskan',
      heldDrop: 'Tolak',
      heldForwardTitle: 'Kirim tanpa diubah',
      heldDropTitle: 'Jawab aplikasi dengan 502 Bad Gateway; server tidak menerima apa pun',
      heldOpenTitle: 'Buka di editor untuk mengubahnya',
      secLeft: '{s} dtk',
      autoIn_forward: 'diteruskan dalam {s} dtk',
      autoIn_synthetic: 'ditolak dalam {s} dtk',
      autoIn_abort: 'ditutup dalam {s} dtk',
      o_forwarded: 'diteruskan',
      o_modified: 'diteruskan dengan perubahan',
      o_synthetic: 'ditolak (jawaban {n})',
      o_aborted: 'koneksi ditutup',
      o_autoForwarded: 'diteruskan oleh timer',
      o_autoSynthetic: 'ditolak oleh timer (jawaban {n})',
      o_autoAborted: 'ditutup oleh timer',
      o_clientGone: 'aplikasi berhenti menunggu',
      o_released: 'dilepas tanpa diubah',
      o_notHeld: 'tidak ditahan',
      o_repeatDropped: 'ditolak sebagai pengulangan',
      decidedPhone: 'Sudah diputuskan di ponsel: {o}.',
      decidedWeb: 'Sudah diputuskan di tab lain: {o}.',
      decidedSystem: 'Sudah diputuskan: {o}.',
      decidedReleased: 'Dilepas tanpa diubah: intersepsi dimatikan atau permintaan dihapus di ponsel.',
      heldSentUnchanged: 'Diteruskan tanpa diubah: suntingan Anda tidak dikirim. Suntingan tetap di sini untuk dikirim sebagai salinan.',
      clientGone: 'Aplikasi tidak lagi menunggu jawaban, jadi permintaan tidak dikirim.',
      heldNoLonger: 'Permintaan tidak lagi ditahan.',
      notHeldBecause: 'tidak ditahan: {r}',
      nh_no_observer: 'tidak ada yang melihat',
      nh_queue_full: 'terlalu banyak permintaan ditahan sekaligus',
      nh_app_host_full: 'terlalu banyak yang ditahan untuk aplikasi dan host ini',
      nh_bytes_full: 'body yang ditahan memakai semua memori yang disediakan',
      nh_body_too_large: 'body melebihi batas',
      nh_body_unbounded: 'body tidak punya akhir yang diketahui',
      nh_body_slow: 'body datang terlalu lambat',
      nh_excluded: 'jenis ini tidak diintersepsi (gRPC, SSE, CONNECT)',
      by_phone: 'di ponsel',
      by_web: 'dari web',
      by_timer: 'oleh timer',
      by_system: 'oleh HttpSapsan',
      heldFor: 'ditahan {d}',
      notifHeld: 'Permintaan ditahan',
      rulesHead: 'Aturan intersepsi',
      rulesNone: 'Belum ada aturan: tidak ada yang ditahan.',
      ruleUnknownApp: 'aplikasi tak dikenal',
      ruleHold: 'Tahan',
      ruleSkip: 'Lewati',
      ruleAnyMethod: 'metode apa pun',
      ruleAnyHost: 'host apa pun',
      ruleAnyApp: 'aplikasi apa pun',
      ruleHttpsOnly: 'hanya HTTPS',
      ruleOff: 'nonaktif',
      icTimer: 'Timer {s} dtk, lalu: {a}',
      icQuic: 'QUIC diblokir selama intersepsi aktif, jadi aplikasi beralih ke TCP.',
      icNoQuic: 'QUIC tidak diblokir: permintaan lewat HTTP/3 lolos tanpa ditahan.',
      icReadOnly: 'Aturan diubah di ponsel.',
      icSwitch: 'Intersepsi',
      releasedN: 'Diteruskan: {n}',
      heldDone: 'Selesai',
      heldInvalid: 'Ponsel menolak perubahan: {e}',
      heldTab: 'Ditahan',
      heldHostFixed: 'Hanya path dan query yang bisa diubah: skema, host, dan port tetap seperti semula.',
      modForward: 'Ubah dan teruskan',
      modForwardTitle: 'Kirim dengan perubahan yang dibuat di sini',
      drop502: 'Tolak (502)',
      dropAbort: 'Tutup koneksi',
      extend15: '+15 dtk',
      extendTitle: 'Tahan 15 dtk lagi. Aplikasi dengan OkHttp biasanya menyerah setelah sekitar 7 dtk menunggu, apa pun yang ditunjukkan timer.',
      sendCopy: 'Kirim salinan',
      sendCopyTitle: 'Mengirim isi editor saat ini sebagai permintaan baru dari ponsel',
      stHeld: 'jeda',
      openHeld: 'Buka di editor',
      kIntercept: 'Intersepsi',
      origRequest: 'Permintaan asli (sebelum diubah)',
      // Mocks and rewrites.
      mkBtn: 'Mock',
      mkBtnTitle: 'Mock dan penulisan ulang: menjawab sebagai pengganti server, mengubah permintaan dan respons',
      mkTitle: 'Mock dan penulisan ulang',
      mkInd: { other: 'Mock: {n} aturan' },
      mkIndTitle: 'Aturan mock aktif dan mengubah lalu lintas langsung. Klik untuk melihatnya.',
      mkChip: 'Mock',
      mkEnabled: 'Mock aktif',
      mkEnabledTitle: 'Sakelar untuk semua aturan. Berbeda dengan penahanan, mock tetap aktif saat perekaman dimulai lagi.',
      mkStateOn: 'aktif',
      mkStateIdle: 'tidak ada aturan aktif',
      mkStateOff: 'mati',
      mkNew: 'Aturan baru',
      mkNewRule: 'Aturan baru',
      mkUnsaved: 'belum disimpan',
      mkImport: 'Impor',
      mkImportAdd: 'Impor dan tambahkan ke aturan',
      mkImportReplace: 'Impor sebagai pengganti semua aturan',
      mkExport: 'Ekspor ke JSON',
      mkEmpty: 'Belum ada aturan. Buat satu, atau buka sebuah permintaan dan pilih "Buat mock dari respons ini" di menunya.',
      mkNoSel: 'Pilih aturan di kiri',
      mkOrderHint: 'Urutan penting: untuk tiap jenis perubahan, aturan aktif pertama yang cocok yang dipakai.',
      mkNotHere: 'Aturan tidak pernah menyentuh lalu lintas HttpSapsan sendiri, host yang dilewati (tidak didekripsi), handshake WebSocket, dan CONNECT. Selama mock aktif, QUIC diblokir sehingga aplikasi memakai TCP.',
      mkRuleOn: 'Aturan aktif',
      mkUp: 'Naikkan',
      mkDown: 'Turunkan',
      mkHitsTitle: 'Cocok: {n}. Terakhir: {t}.',
      mkHitsNever: 'Belum pernah cocok.',
      mkShadowed: 'Tidak berpengaruh: “{r}” diterapkan lebih dulu pada permintaan yang sama',
      mkShadowedMock: 'Tidak berpengaruh: mock “{r}” menjawab permintaan ini',
      mkBypass: 'Di sebagian atau semua aplikasi, host ini diteruskan tanpa dekripsi (pengecualian), jadi aturan tidak berlaku di sana: {h}',
      mkName: 'Nama',
      mkNamePh: 'Opsional: tampil di daftar',
      mkAction: 'Fungsinya',
      act_mock: 'Ganti respons',
      act_rewriteResponse: 'Tulis ulang respons',
      act_rewriteRequest: 'Tulis ulang permintaan',
      actShort_mock: 'Mock',
      actShort_rewriteResponse: 'Respons',
      actShort_rewriteRequest: 'Permintaan',
      actHint_mock: 'HttpSapsan menjawab sendiri: server tidak dipanggil. Aturan penahanan tetap menahan permintaan lebih dulu.',
      actHint_rewriteResponse: 'Permintaan dikirim ke server; jawabannya diubah di jalan kembali.',
      actHint_rewriteRequest: 'Permintaan diubah sebelum dikirim ke server. Penahanan dan aturan lain melihat permintaan yang sudah diubah.',
      mkMatch: 'Permintaan mana',
      mkHosts: 'Host',
      mkHostsPh: 'api.example.com, *.example.com (kosong: host apa pun)',
      mkMethods: 'Metode',
      mkMethodsPh: 'GET, POST (kosong: apa pun)',
      mkPath: 'Path',
      mkPathPrefix: 'diawali',
      mkPathGlob: 'mask dengan *',
      mkPathPh: '/v1/users (kosong: path apa pun)',
      mkQuery: 'Parameter query',
      mkQueryName: 'Nama',
      mkQueryValue: 'Nilai (kosong: apa pun, boleh *)',
      mkApps: 'Aplikasi',
      mkAppsPh: 'nama paket (kosong: aplikasi apa pun; ? untuk lalu lintas tanpa aplikasi)',
      mkAppsSeen: 'Tambahkan aplikasi dari rekaman',
      mkAppsNone: 'Belum ada aplikasi di rekaman.',
      mkResponse: 'Respons',
      mkRequest: 'Permintaan',
      mkStatus: 'Status',
      mkStatusKeep: 'tidak berubah',
      mkStatusMockHint: 'Dari 200 sampai 599; kosong berarti 200.',
      mkStatusHint: 'Dari 200 sampai 599; kosong mempertahankan status server.',
      mkHeadersHint: 'Content-Length diatur oleh HttpSapsan. Content-Type dikenali dari teks atau file jika tidak diisi di sini.',
      mkHeaderOps: 'Perubahan header',
      mkOp: 'Perubahan',
      op_set: 'Atur',
      op_add: 'Tambah',
      op_remove: 'Hapus',
      mkAddChange: 'Tambah perubahan',
      mkHeaderOpsHint: 'Atur mengganti semua header bernama itu, Tambah menambahkan satu lagi, Hapus membuangnya. Content-Length, Transfer-Encoding, dan header hop-by-hop diatur oleh HttpSapsan.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding, dan header hop-by-hop tidak bisa diubah.',
      mkMethod: 'Metode',
      mkMethodKeep: 'tidak berubah',
      mkNewPath: 'Path baru',
      mkNewPathPh: '/v2/users (tanpa query; kosong: tidak berubah)',
      mkQueryOps: 'Perubahan parameter query',
      mkAddParam: 'Tambah parameter',
      bk_keep: 'Tidak berubah',
      bk_empty: 'Kosong',
      bk_inline: 'Teks',
      bk_file: 'File',
      bk_findReplace: 'Cari dan ganti',
      mkBodyEmpty: 'Jawaban tanpa body.',
      mkBodyKeep: 'Body dikirim apa adanya.',
      mkInlineSize: '{s} dari {n}',
      mkInlineOver: 'Lebih dari {n}: simpan sebagai file.',
      mkToFile: 'Simpan sebagai file',
      mkInlineHint: 'Dikirim sebagai teks UTF-8. Untuk data biner atau body di atas 1 MB gunakan file.',
      mkWholeHint: 'Mengganti seluruh body. Respons terkompresi dikirim tanpa kompresi.',
      mkBinary: 'Body biner, {n}',
      mkReplaceText: 'Semua aturan di ponsel diganti dengan aturan dari file, dan file body dari aturan yang dihapus ikut dihapus.',
      mkBinToText: 'Ganti dengan teks',
      mkPick: 'Pilih file',
      mkPickOther: 'Pilih file lain',
      mkDrop: 'atau letakkan di sini (hingga {n})',
      mkUploading: 'Mengunggah: {p}%',
      mkUploadFail: 'Tidak bisa mengunggah file: {e}',
      mkFileTooBig: 'File lebih besar dari {n}.',
      mkNoSpace: 'File body di ponsel sudah memakai {n}: hapus beberapa aturan dulu.',
      mkFileHint: 'Dikirim dari penyimpanan ponsel sambil dibaca, tidak pernah dimuat utuh. Content-Type dan Content-Length diambil dari file jika tidak diisi di atas.',
      mkUseFileType: 'Pakai jenis dari file: {type}',
      mkFileReqHint: 'Dikirim dari penyimpanan ponsel sebagai pengganti body permintaan.',
      mkFind: 'Cari',
      mkReplace: 'Ganti dengan',
      mkRegex: 'Ekspresi reguler',
      mkIgnoreCase: 'Abaikan huruf besar/kecil',
      mkAddPair: 'Tambah pasangan',
      mkFrHint: 'Body terkompresi diurai dan dikirim tanpa kompresi. Body di atas {n} dan stream (gRPC, SSE) lewat tanpa perubahan. Dalam ekspresi reguler, $1 menyisipkan grup pertama.',
      mkDelay: 'Penundaan',
      mkDelayL: 'Penundaan sebelum jawaban, detik',
      mkDelayHint: 'Dari 0 sampai {n} dtk. Berlaku untuk semua jenis aturan.',
      mkSave: 'Simpan',
      mkSaved: 'Tersimpan di ponsel.',
      mkRuleGone: 'Aturan ini sudah dihapus di ponsel. Menyimpan akan membuatnya lagi.',
      mkRevert: 'Batalkan perubahan',
      mkDelete: 'Hapus aturan',
      mkDelTitle: 'Hapus aturan?',
      mkDelText: 'Aturan "{n}" akan dihapus dari ponsel.',
      mkDelFile: 'File body-nya {f} juga dihapus dan tidak bisa dikembalikan.',
      mkDiscardTitle: 'Buang perubahan?',
      mkDiscardText: 'Aturan di editor punya perubahan yang belum disimpan.',
      mkDiscard: 'Buang',
      mkReplaceTitle: 'Ganti semua aturan?',
      mkReplaceOk: 'Ganti',
      mkImported: 'Aturan diimpor: {n}.',
      mkMissing: 'Dimatikan sampai file body-nya dipilih lagi: {ids}.',
      mkImportBad: 'Tidak bisa mengimpor: {e}',
      mkErrRule: 'Aturan #{n}: {e}',
      mkFromFlow: 'Buat mock dari respons ini',
      mkFromReq: 'Buat mock',
      mkFromFlowNo: 'Tidak bisa membuat mock: {e}',
      tagMock: 'Mock',
      tagRewritten: 'Ditulis ulang',
      tagMockTitle: 'Dijawab oleh aturan mock #{n}: server tidak dipanggil',
      tagReqTitle: 'Permintaan ditulis ulang oleh aturan #{n}',
      tagRespTitle: 'Respons ditulis ulang oleh aturan #{n}',
      kMock: 'Mock',
      tr_request: 'permintaan ditulis ulang (#{n})',
      tr_mock: 'dijawab oleh mock (#{n})',
      tr_response: 'respons ditulis ulang (#{n})',
      tr_body: 'body diubah',
      tr_delay: 'ditunda {d}',
      tr_skipped: 'aturan #{n} dilewati: {r}',
      sk_body_too_large: 'body melebihi batas untuk perubahan',
      sk_body_slow: 'body datang terlalu lambat',
      sk_streaming: 'sebuah stream (gRPC, SSE)',
      sk_undecodable: 'body tidak bisa diurai',
      sk_file_missing: 'file body tidak ada',
      sk_bad_url: 'URL baru tidak dapat disusun',
      sk_client_body: 'body dari aplikasi tidak bisa dibaca',
      origReqMock: 'Permintaan sebelum diubah aturan #{n}',
      origRespMock: 'Respons sebelum diubah aturan #{n}',
      mkSameBody: 'tidak berubah',
      mkBodyNotKept: 'diubah (aslinya tidak disimpan)',
      me_name: 'nama lebih dari 200 karakter',
      me_delay: 'penundaan harus 0 sampai 60 dtk',
      me_status: 'status harus angka dari 200 sampai 599',
      me_notHeader: '{h} bukan header',
      me_headerName: 'nama header tidak valid {h}',
      me_locked: '{h} tidak bisa diubah: diatur oleh HttpSapsan',
      me_headerValue: 'nilai header {h} berisi baris baru atau karakter yang tidak diizinkan',
      me_method: 'metode tidak valid {m}',
      me_newPath: 'path baru harus diawali / dan tanpa query, spasi, tanda kutip, kurung kurawal, < > [ ] | \\ ^ `, atau karakter kontrol (kodekan dengan %)',
      me_hostInvalid: 'bukan host: {h}. Masukkan nama seperti api.example.com, tanpa https:// dan path; port setelah titik dua',
      me_pathStar: '"Diawali" membandingkan teks apa adanya, termasuk *. Untuk mask, pilih "Mask dengan *"',
      me_replaceLong: 'teks cari atau ganti lebih dari 64 KB',
      me_inlineTotal: 'body teks semua aturan bersama-sama memakai lebih dari {n} MB: simpan yang besar sebagai file',
      me_queryParam: 'parameter query berisi karakter kontrol atau terlalu panjang',
      me_inline: 'body teks maksimal 1 MB: gunakan file',
      me_noFile: 'file body belum dipilih',
      me_fileMissing: 'file body tidak ada: pilih lagi',
      me_fileBig: 'file body lebih dari 100 MB',
      me_frMock: 'mock menjawab dengan body utuh: cari dan ganti untuk penulisan ulang',
      me_frPairs: 'cari dan ganti butuh 1 sampai {n} pasangan',
      me_frEmpty: 'kolom "Cari" kosong',
      me_regex: 'ekspresi reguler tidak valid: {e}',
      me_maxRules: 'maksimal {n} aturan',
      me_notJson: 'bukan file JSON',
      ff_noResp: 'permintaan tidak punya respons',
      ff_active: 'respons belum selesai',
      ff_cut: 'ponsel hanya menyimpan awal body, jadi tidak bisa disalin utuh',
      ff_undecodable: 'body respons tidak bisa diurai',
      requestsN: { other: '{n} permintaan' },
      shownRequestsN: { other: '{n} permintaan ditampilkan' },
      navTraffic: 'Trafik',
      navColls: 'Koleksi',
      navDrafts: 'Draf',
      segRequests: 'Permintaan',
      tabParams: 'Parameter',
      keysSend: 'kirim',
      closeTab: 'Tutup tab',
      closeOthers: 'Tutup tab lain',
      changedMark: 'Diubah',
      changedKept: 'Diubah, aslinya tetap tersimpan',
      changedSaved: 'Diubah, belum disimpan',
      revert: 'Kembalikan',
      keptDraft: 'Disimpan di Draf',
      draftsHint: 'Permintaan yang Anda tulis atau ubah tetap di sini selama tab browser terbuka.',
      respEmpty: 'Respons muncul di sini setelah permintaan dikirim',
      layCol: 'Bertumpuk',
      layRow: 'Berdampingan',
      layNarrow: 'Ruang tidak cukup: lebarkan jendela',
      modeEdit: 'Edit',
      modeView: 'Lihat',
      addCookie: 'Tambah cookie',
      heldNone: 'Saat ini tidak ada yang ditahan',
      heldOff: 'Penahanan nonaktif',
      coNew: 'Koleksi baru',
      coImport: 'Impor',
      coExport: 'Ekspor untuk Postman',
      coSearch: 'Cari di koleksi',
      coEmpty: 'Belum ada koleksi',
      coEmptyHint: 'Simpan permintaan dari trafik, atau lepas file koleksi Postman di sini. Koleksi disimpan di ponsel.',
      coNewFolder: 'Folder baru',
      coRename: 'Ganti nama',
      coVars: 'Variabel',
      coVarsHint: 'Permintaan dapat memakainya sebagai {{name}}.',
      coAddVar: 'Tambah variabel',
      coVarsPick: 'Yang dicentang menjadi variabel “{name}”. Nilainya sudah diambil dari permintaan.',
      coVarsNone: 'Tanpa variabel',
      coVarInUrl: '{name} di URL',
      coVarUpdate: 'akan diperbarui',
      coVarsN: 'variabel: {n}',
      coVarTaken: 'Nama ini sudah ada',
      coExportTitle: 'Ekspor nilainya juga?',
      coExportText: 'Variabel bisa berisi token dan kunci. Yang tertulis di permintaan itu sendiri masuk ke berkas apa adanya.',
      coExportWith: 'Dengan nilai',
      coCreate: 'Buat',
      coDelQ: 'Hapus “{c}”?',
      coDelColl: 'Koleksi dihapus dari ponsel: {n}. Tindakan ini tidak dapat dibatalkan.',
      coDelItem: 'Dihapus dari koleksi di ponsel beserta seluruh isinya. Tindakan ini tidak dapat dibatalkan.',
      coImported: '“{c}” diimpor: {n}',
      coFailed: 'Ponsel menolak: {e}',
      coSaveTo: 'Simpan ke koleksi',
      coSaveTitle: 'Simpan ke koleksi',
      coReqName: 'Nama permintaan',
      coWhich: 'Koleksi',
      coNewOpt: 'Koleksi baru…',
      coAdded: 'Ditambahkan ke “{c}”: {n}',
      coSame: 'sudah ada: {n}',
      coNoBody: 'tanpa body lengkap: {n}',
      coNothing: 'Tidak ada permintaan HTTP untuk disimpan di sini',
      coSaved: 'Tersimpan',
      coAuth: 'Otorisasi: {a}',
      coNoValue: 'Tidak ada nilai untuk: {v}. Atur di variabel koleksi.',
      coErrTooMany: 'Paling banyak {n} koleksi. Hapus salah satu dulu.',
      coErrTooLarge: 'Ukuran koleksi paling besar {n} MB.',
      coErrTooManyItems: 'Koleksi paling banyak berisi {n} folder dan permintaan.',
      coErrGone: 'Koleksi sudah tidak ada.',
      coErrItemGone: 'Item ini sudah tidak ada di koleksi.',
      coErrVarName: 'Nama tidak boleh berisi kurung kurawal',
      coErrFormat: 'Bukan koleksi Postman berformat v2.1 atau v2.0.',
      coErrComplex: 'File koleksi rusak atau terlalu rumit.',
      coErrStorage: 'Tidak dapat menulis ke penyimpanan ponsel. Periksa apakah masih ada ruang kosong.',
      coErrNotJson: 'Bukan file koleksi (seharusnya JSON).',
      coVarDelText: 'Permintaan yang tidak terkirim tanpanya: {n}',
      coChanged: 'Ganti permintaan di ponsel?',
      coChangedText: 'Permintaan itu diubah setelah tab ini membacanya. Menyimpan akan menggantinya dengan isi tab ini.',
      coFiles: 'File tidak disimpan dalam koleksi Postman: pilih lagi sebelum mengirim.',
      navFinds: 'Temuan',
      navSteps: 'Langkah',
      stepsEmptyText: 'Di ponsel, aktifkan gambar layar di Ringkasan, tekan Mulai, lalu gunakan aplikasinya. Setiap langkah menampilkan layar dan permintaan pada saat itu.',
      stepsEmptyTitle: 'Belum ada langkah',
      stepN: 'Langkah {n}',
      stepBefore: 'Sebelum',
      stepAfter: 'Sesudah',
      stepBackgroundN: 'Di latar belakang: {n}',
      pictureProtected: 'Aplikasi tidak mengizinkan layar ini direkam',
      pictureHidden: 'Aplikasi tidak sedang tampil di layar',
      pictureStopped: 'Perekaman layar sudah berhenti',
      pictureGone: 'Dihapus untuk mengosongkan ruang',
      stepOnScreen: 'Apa yang ada di layar',
      stepsSelectedN: 'Dipilih: {n}',
      stepsSelectAll: 'Pilih semua',
      stepsDeleteTitle: { other: 'Hapus {n} langkah?' },
      stepsDeleteText: 'Gambarnya ikut dihapus. Permintaan tetap ada di daftar.',
      report: 'Laporan',
      reportReview: 'Semua yang terlihat di gambar ini akan masuk ke laporan. Tutupi bagian yang tidak boleh dilihat orang lain, atau keluarkan gambarnya.',
      reportHide: 'Sembunyikan token dan sandi',
      reportHideOn: 'Nama, alamat, dan data pribadi lain dalam permintaan tetap apa adanya.',
      reportHideOff: 'Siapa pun yang membuka laporan akan melihat token dan sandi, dan mungkin bisa masuk ke akun.',
      reportBodies: 'Isi permintaan dan respons',
      reportPaint: 'Tutupi',
      reportTakeOut: 'Keluarkan gambar',
      reportPutBack: 'Kembalikan',
      reportTakenOut: 'Gambar dikeluarkan',
      reportSave: 'Simpan',
      reportHidden: 'disembunyikan',
      reportMessages: 'Pesan',
      goBack: 'Sebelumnya',
      goOn: 'Berikutnya',
      reportCut: 'Hanya bagian awal yang ditampilkan, total {size}',
      reportNoteHidden: 'Token, sandi, dan cookie disembunyikan. Nomor yang sama berarti nilai yang sama.',
      reportNoteTime: 'Gambar dan permintaan dicocokkan hanya berdasarkan waktu: belum tentu layar inilah yang mengirimnya.',
      choose: 'Pilih',
      undo: 'Urungkan',
      done: 'Selesai',
      reportPaintHint: 'Gambar persegi panjang di atas bagian yang tidak boleh dilihat orang lain.',
      reportTooBig: 'Laporan terlalu besar. Pilih lebih sedikit langkah.',
      findingsOff: 'Pencarian temuan dimatikan di pengaturan aplikasi.',
      findings: 'Temuan keamanan',
      findingsNone: 'Tidak ada temuan',
      findingsNoneText: 'Kebocoran dan titik lemah dari permintaan yang ditangkap akan muncul di sini.',
      findingsSaveFalse: 'Simpan yang salah ke berkas',
      findingsNoFalse: 'Belum ada temuan yang ditandai salah',
      findingsOpen: 'Terbuka',
      findingsConfirmed: 'Terbukti',
      findingsNoOpen: 'Tidak ada temuan terbuka',
      findingsNoOpenText: 'Temuan baru akan muncul di sini.',
      findingsNoConfirmed: 'Belum ada temuan yang terbukti',
      findingsNoConfirmedText: 'Buka temuan dan ketuk “Terbukti” jika masalahnya nyata.',
      findingsNoFalseText: 'Buka temuan dan ketuk “Salah” jika tidak ada masalah.',
      findingCheck: 'periksa',
      findingConfirmed: 'Terbukti',
      findingFalse: 'Salah',
      findingsFalse: 'Salah',
      findingWhy: 'Mengapa penting',
      endpointsN: 'Endpoint ({n})',
      findingFix: 'Cara memperbaiki',
      findingRequests: 'Permintaan dengan temuan ini',
      findingSave: 'Simpan',
      findingSaved: 'Disimpan',
      findingSavedText: 'Disimpan bersama permintaannya. Temuan tetap ada di “Temuan tersimpan” meskipun Anda menghapus lalu lintas.',
      findingsSaved: 'Temuan tersimpan',
      findingUnsaveTitle: 'Hapus temuan tersimpan?',
      findingUnsaveText: 'Permintaan yang disimpan bersamanya juga dihapus.',
      findingsSavedNone: 'Tidak ada temuan tersimpan',
      findingsSavedNoneText: 'Buka temuan dan ketuk “Simpan”. Temuan tetap di sini meskipun permintaan, host, atau aplikasinya sudah tidak ada.',
      findingRequestHeader: 'Header permintaan',
      findingResponseHeader: 'Header respons',
      riskHigh: 'Tinggi',
      riskMedium: 'Sedang',
      riskLow: 'Rendah',
      findingsHigh: 'Tinggi',
      findingsMedium: 'Sedang',
      findingsLow: 'Rendah',
      bodyHint: 'Body permintaan',
      mockResponseBodyHint: 'Body respons',
      showValue: 'Tampilkan nilai',
      hideValue: 'Sembunyikan nilai',
      fdSecretSent: 'Aplikasi mengirim kunci rahasia {name}',
      fdSecretAnswer: 'Kunci rahasia {name} di respons',
      fdSecretWhy: 'Siapa pun yang melihat lalu lintas ini bisa mengambil kunci dan bertindak atas nama layanan: membaca datanya atau memakai uangnya.',
      fdSecretFix: 'Cabut kuncinya, terbitkan yang baru, dan simpan hanya di server.',
      fdTokenElsewhere: 'Token {host} dikirim ke situs lain',
      fdTokenElsewhereWhy: 'Siapa pun yang menerima token bisa masuk sebagai pengguna.',
      fdTokenElsewhereFix: 'Kirim token hanya ke server yang menerbitkannya.',
      fdPasswordUrl: 'Kata sandi di URL',
      fdPasswordUrlWhy: 'URL tersimpan di log server, beserta kata sandinya.',
      fdPasswordUrlFix: 'Kirim kata sandi di isi permintaan POST.',
      fdTokenUrl: 'Token akses di URL',
      fdTokenUrlWhy: 'URL tersimpan di log dan riwayat. Siapa pun yang membacanya di sana bisa masuk ke akun.',
      fdTokenUrlFix: 'Kirim token di header Authorization.',
      fdCleartextLogin: 'Masuk tanpa enkripsi',
      fdCleartextLoginWhy: 'Siapa pun di Wi-Fi yang sama melihat kata sandi atau sesi dan bisa masuk sebagai pengguna.',
      fdCleartext: 'Permintaan tanpa enkripsi',
      fdCleartextWhy: 'Siapa pun di Wi-Fi yang sama bisa membaca dan mengubahnya.',
      fdPersonalClear: 'Data pribadi tanpa enkripsi',
      fdPersonalClearWhy: 'Siapa pun di Wi-Fi yang sama bisa membaca nomor telepon, nama, atau tanggal lahir pengguna.',
      fdCleartextFix: 'Beralih ke HTTPS dan matikan HTTP biasa di aplikasi.',
      fdJwtUnsigned: 'Token tanpa tanda tangan',
      fdJwtGuessable: 'Token dengan kunci yang mudah ditebak: {key}',
      fdJwtForgeWhy: 'Siapa pun bisa membuat token seperti itu untuk pengguna mana pun dan masuk dengannya.',
      fdJwtForgeFix: 'Tanda tangani token dengan kunci acak yang panjang dan tolak yang tanpa tanda tangan.',
      fdJwtLong: { other: 'Token berlaku {n} hari' },
      fdJwtForever: 'Token tidak pernah kedaluwarsa',
      fdJwtLongWhy: 'Token yang dicuri tetap berfungsi selama itu.',
      fdJwtLongFix: 'Terbitkan token untuk hitungan menit atau jam dan perbarui dengan refresh token.',
      fdPasswordAnswer: 'Kata sandi di respons',
      fdPasswordAnswerWhy: 'Server tidak boleh mengembalikan kata sandi, bahkan sebagai hash: hash bisa dipecahkan.',
      fdPasswordAnswerFix: 'Hapus kolom ini dari respons.',
      fdClientTrusted: 'Aplikasi menentukan “{field}” sendiri',
      fdClientTrustedWhy: 'Jika server memercayainya, siapa pun bisa memasukkan nilainya sendiri. Ubah di permintaan dan lihat apa yang dilakukan server.',
      fdClientTrustedFix: 'Hitung nilainya di server dan abaikan yang dikirim.',
      fdObjectId: 'Akses lewat nomor: {name}',
      fdObjectIdWhy: 'Jika server tidak memeriksa pemiliknya, nomor lain membuka data orang lain. Coba dengan dua akun Anda sendiri.',
      fdObjectIdFix: 'Periksa di server bahwa data itu milik pengguna.',
      fdSharedLogin: 'Satu login untuk semua: {login}',
      fdSharedLoginWhy: 'Aplikasi masuk atas namanya sendiri. Siapa pun bisa mengambil sandi ini dari aplikasi dan memakai server atas namanya.',
      fdSharedLoginFix: 'Hapus sandi dari aplikasi, ganti di server, dan beri akses terpisah untuk tiap pengguna.',
      fdUrlPhone: 'Nomor telepon di URL',
      fdUrlEmail: 'Alamat email di URL',
      fdUrlPersonWhy: 'URL tersimpan di log server dan proksi, dan nomor atau alamat lain mudah dimasukkan. Periksa jawaban server dengan dua akun Anda sendiri.',
      fdUrlPersonFix: 'Kirim di isi permintaan dan periksa di server siapa yang meminta.',
      fdLookupPhone: 'Orang dicari lewat nomor telepon',
      fdLookupEmail: 'Orang dicari lewat email',
      fdLookupWhy: 'Jika server menjawab nomor atau alamat apa pun, data orang lain bisa dikumpulkan dengan mencobanya. Coba dengan dua akun Anda sendiri.',
      fdLookupFix: 'Kembalikan hanya data pengguna yang sudah masuk.',
      fdServerError: 'Kesalahan membocorkan detail internal: {what}',
      fdServerErrorWhy: 'Terlihat cara kode dan basis data dibuat, dan itu memudahkan serangan.',
      fdServerErrorFix: 'Jawab dengan pesan umum dan simpan detailnya di log server.',
      fdDatabase: 'Alamat basis data beserta kata sandinya',
      fdDatabaseWhy: 'Siapa pun yang melihatnya bisa masuk ke basis data dan membaca atau mengubah semuanya, jika basis data terbuka ke internet.',
      fdDatabaseFix: 'Ganti kata sandinya, simpan alamat hanya di server, dan tutup basis data dari koneksi luar.',
      fdServerFile: 'Server memberikan berkasnya sendiri: {what}',
      fdServerFileWhy: 'Berkas server bukan untuk pengguna. Satu berkas seperti ini sering berarti berkas lain juga bisa dibaca, termasuk yang berisi kata sandi.',
      fdServerFileFix: 'Jangan menyusun jalur berkas dari kiriman aplikasi, dan pastikan kode dijalankan, bukan dikirim sebagai teks.',
      fdJavaObject: 'Aplikasi mengirim objek Java',
      fdJavaObjectWhy: 'Jika server membukanya tanpa pemeriksaan, objek yang diubah bisa membuatnya menjalankan kode orang lain.',
      fdJavaObjectFix: 'Kirim data biasa, misalnya JSON. Jika objek Java diperlukan, izinkan hanya kelas yang dikenal.',
      fdInternal: 'Alamat internal di respons',
      fdInternalWhy: 'Terlihat cara jaringan di balik server dibuat.',
      fdInternalFix: 'Berikan hanya alamat publik.',
      fdVersion: 'Server memberi tahu versinya: {version}',
      fdVersionWhy: 'Celah yang diketahui dari versi itu mudah dicari.',
      fdVersionFix: 'Sembunyikan versi di pengaturan server.',
      fdCard: 'Nomor kartu lengkap di respons',
      fdCardWhy: 'Siapa pun yang menerima respons mendapat nomor kartunya.',
      fdCardFix: 'Kirim hanya empat digit terakhir.',
      fdTrackerEmail: 'Alamat email dikirim ke analitik',
      fdTrackerPhone: 'Nomor telepon dikirim ke analitik',
      fdTrackerLocation: 'Lokasi dikirim ke analitik',
      fdTrackerIban: 'Nomor rekening bank dikirim ke analitik',
      fdTrackerWhy: 'Perusahaan lain menerima data pribadi pengguna, sering kali tanpa sepengetahuannya.',
      fdTrackerFix: 'Jangan kirim, atau ganti dengan pengenal acak.',
      secRulesTitle: 'Aturan keamanan',
      secRulesNone: 'Belum ada aturan',
      rulesBuiltin: 'Aturan bawaan',
      rulesBuiltinNote: 'Penganalisis bekerja dengan aturan ini. Tidak bisa diedit, tetapi bisa dimatikan atau dijadikan dasar aturan Anda.',
      ruleNotReported: 'Tingkat rendah: mati sampai Anda menyalakannya.',
      rulesSearchHint: 'Nama, id, pola, atau kolom',
      ruleDeleted: 'Aturan dihapus',
      copyIt: 'Salin',
      ruleMakeOwn: 'Buat milik saya dari ini',
      rulesNoneText: 'Tambah aturan atau impor set bersama untuk memeriksa lalu lintas dengan polamu sendiri.',
      ruleAdd: 'Tambah aturan',
      ruleTitleLabel: 'Judul temuan',
      ruleLevel: 'Tingkat',
      rulePatternKind: 'Kecocokan',
      ruleContains: 'Mengandung',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Abaikan huruf besar/kecil',
      ruleWhere: 'Di mana dicari',
      ruleWhereHint: 'Kosongkan untuk mencari di mana saja.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'Header permintaan',
      ruleWhereReqBody: 'Isi permintaan',
      ruleWhereRespHeader: 'Header respons',
      ruleWhereRespBody: 'Isi respons',
      ruleHost: 'Host (opsional)',
      ruleMethod: 'Metode (opsional)',
      ruleWhyLabel: 'Kenapa penting (opsional)',
      ruleFixLabel: 'Cara memperbaiki (opsional)',
      ruleDelete: 'Hapus',
      ruleNeedsPattern: 'Aturan perlu judul dan pola',
      rulesMine: 'Aturan saya',
      rulesOnN: 'Aktif ({n})',
      rulesOffN: 'Nonaktif ({n})',
      rulesCount: '{on} dari {n} aktif',
      rulesShown: '{n} dari {all}',
      rulesMoreN: 'Tampilkan lagi ({n})',
      rulesSort: 'Urutkan',
      rulesSortId: 'Menurut nomor',
      rulesSortName: 'Menurut nama',
      rulesSortLevel: 'Tingkat tinggi dulu',
      ruleBasedOn: 'Berdasarkan {id}',
      ruleBasedOnText: 'Pemeriksaannya sama dengan aturan bawaan, termasuk syaratnya. Judul, tingkat, host, metode, dan daftar di bawah milik Anda.',
      ruleWordsHint: 'Pisahkan dengan koma. Kosong: seperti aturan bawaan.',
      ruleNeedsTitle: 'Aturan perlu judul',
      ruleBuiltinOn: '{id} masih aktif dan akan menemukan hal yang sama',
      ruleTurnOff: 'Matikan',
      rulesImport: 'Impor',
      rulesExport: 'Ekspor',
      rulesBadFile: 'Berkas itu bukan daftar aturan',
      rulesNoNew: 'Tidak ada aturan baru',
      rulesImported: { other: '{n} aturan ditambahkan' },
      allHostsN: 'Semua ({n})',
      noMatches: 'Tidak ada hasil',
      regexGroupUnclosed: 'Kurung ( belum ditutup',
      regexGroupUnopened: 'Kurung ) berlebih',
      regexClassUnclosed: 'Kurung [ belum ditutup',
      regexNothingToRepeat: 'Tidak ada yang bisa diulang sebelumnya',
      regexLookAround: '(?=…), (?!…) dan (?<=…) tidak didukung',
      regexBackReference: 'Rujukan ke grup, seperti \\1, tidak didukung',
      regexEscape: 'Urutan tidak dikenal setelah \\',
      regexTooBig: 'Pola terlalu besar',
      regexBad: 'Kesalahan regex: {reason}',
      regexAt: '{what}, karakter {n}',
    },
    pl: {
      loginTitle: 'Tryb desktopowy',
      loginText: 'Wpisz 6-cyfrowy kod z HttpSapsan na telefonie (Ustawienia → Tryb desktopowy).',
      codeLabel: 'Kod',
      signIn: 'Zaloguj',
      codeLen: 'Kod ma 6 cyfr.',
      wrongCode: 'Błędny kod. Pozostałe próby: {n}.',
      wrongCodeNoN: 'Błędny kod.',
      rotated: 'Kod zmieniono po zbyt wielu błędnych próbach. Pobierz nowy kod z telefonu.',
      sessionEnded: 'Sesja się zakończyła. Aby zalogować się ponownie, wpisz kod z telefonu.',
      tooMany: 'Zbyt wiele prób. Odczekaj minutę i spróbuj ponownie.',
      loginFailed: 'Logowanie nie powiodło się (HTTP {n}).',
      noConn: 'Brak połączenia z telefonem',
      connecting: 'Łączenie…',
      capturing: 'Przechwytywanie',
      stopped: 'Zatrzymano przechwytywanie',
      paused: 'Aktualizacje wstrzymane',
      liveTitle: 'Na żywo: lista aktualizuje się na bieżąco',
      logout: 'Wyloguj',
      exportBtn: 'Eksportuj',
      exportHar: 'Eksportuj HAR',
      harAll: 'Wszystkie żądania ({n})',
      harFiltered: 'Przefiltrowane ({n})',
      harPreparing: 'Przygotowywanie HAR…',
      harFailed: 'Błąd eksportu HAR',
      postmanNode: 'Eksportuj do Postmana…',
      postmanTitle: 'Eksport do Postmana',
      postmanName: 'Nazwa kolekcji',
      postmanPerEp: 'Jedno żądanie na endpoint',
      postmanPerEpHint: 'Endpoint to ta sama metoda i ścieżka; zostaje ostatnie wywołanie, z odpowiedzią jako przykładem.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'Wszystkie żądania',
      postmanFilteredWhat: 'Przefiltrowane żądania',
      postmanPreparing: 'Przygotowywanie kolekcji Postmana…',
      postmanFailed: 'Błąd eksportu do Postmana',
      exportAction: 'Eksportuj',
      cancel: 'Anuluj',
      theme_phone: 'Motyw: jak w telefonie',
      theme_auto: 'Motyw: systemowy',
      theme_light: 'Motyw: jasny',
      theme_dark: 'Motyw: ciemny',
      theme_warm: 'Motyw: ciemny ciepły',
      theme_dracula: 'Motyw: Dracula',
      appearance: 'Wygląd: motyw i język',
      themeHead: 'Motyw',
      themePhone: 'Jak w telefonie',
      themeAuto: 'Systemowy',
      themeLight: 'Jasny',
      themeDark: 'Ciemny',
      themeWarm: 'Ciemny ciepły',
      themeDracula: 'Dracula',
      langHead: 'Język',
      langAuto: 'Język przeglądarki',
      searchPh: 'Filtr: metoda, host, ścieżka, status, aplikacja…',
      app: 'Aplikacja',
      noApp: 'Nieznana aplikacja',
      sentApp: 'Wysłane z HttpSapsan',
      treeTitle: 'Aplikacje',
      treeSearch: 'Znajdź aplikację, host lub endpoint',
      treeCollapse: 'Zwiń wszystko',
      treeExpandAll: 'Rozwiń wszystko',
      treeNothing: 'Nic nie znaleziono',
      treeWaiting: 'Aplikacje pojawią się tu wraz z ruchem',
      treeFilter: 'Pokaż tylko to',
      treeUnfilter: 'Pokaż wszystko',
      treeExpand: 'Rozwiń',
      treeFold: 'Zwiń',
      copyName: 'Kopiuj nazwę',
      treeResize: 'Przeciągnij, aby zmienić rozmiar drzewa',
      moreActions: 'Więcej działań',
      selectedN: 'wybrano: {n}',
      selectedWhat: 'Wybrane żądania',
      clearBtn: 'Wyczyść wszystkie żądania',
      deleteShown: 'Usuń widoczne ({n})',
      deleteShownQ: 'Usunąć {n}?',
      clearTitle: 'Wyczyścić wszystkie żądania?',
      clearConfirm: 'Znikną też z telefonu. Przypięte żądania zostaną.',
      clearAction: 'Wyczyść',
      cleared: 'Wyczyszczono',
      clearFailed: 'Nie udało się wyczyścić (HTTP {n}).',
      deleteTitle: 'Usunąć żądania?',
      deleteConfirm: 'Do usunięcia tutaj i na telefonie: {n}.',
      deleteAction: 'Usuń',
      deleteOne: 'Usuń',
      deleteN: 'Usuń ({n})',
      deleted: 'Usunięto',
      deletedN: 'Usunięto: {n}',
      deleteFailed: 'Nie udało się usunąć (HTTP {n}).',
      wrapTitle: 'Zawijaj długie wiersze',
      indentN: 'Wcięcie {n}',
      indentTitle: 'Wcięcie JSON: 2 lub 4 spacje',
      highlightAll: 'Podświetl wszystko',
      graphqlQuery: 'Zapytanie GraphQL',
      onlyDecrypted: 'Tylko odszyfrowane',
      errors: 'Błędy',
      reset: 'Resetuj',
      resetFilters: 'Resetuj filtry',
      shownOf: '{a} z {b}',
      colApp: 'Aplikacja',
      colMethod: 'Metoda',
      colStatus: 'Status',
      colSize: 'Rozmiar',
      pinned: 'Przypięte',
      allRequests: 'Wszystkie żądania',
      waiting: 'Oczekiwanie na ruch…',
      waitingHint: 'Włącz przechwytywanie w HttpSapsan na telefonie: żądania będą pojawiać się tu na bieżąco.',
      noMatch: 'Nic nie pasuje do filtra',
      noMatchHint: 'Żądania ukryte przez filtr: {n}.',
      newAbove: '↑ nowe: {n}',
      notDecrypted: 'Nieodszyfrowane',
      metaOnly: 'Tylko metadane',
      certRejectedPinned: 'Aplikacja odrzuciła certyfikat HttpSapsan{r}, choć jest on w magazynie systemowym: najpewniej stosuje pinning certyfikatów. Host przechodzi teraz bez odszyfrowania, tylko metadane.',
      handshakeDropped: 'Aplikacja zamknęła połączenie podczas uzgadniania TLS{r}, nie odrzucając certyfikatu. Przeglądarki często tak anulują żądania; jeśli aplikacja nadal będzie to robić na tym hoście, host będzie przechodził bez odszyfrowania.',
      certRejected: 'Aplikacja nie ufa certyfikatowi HttpSapsan{r} w magazynie użytkownika. Od Androida 7 większość aplikacji ufa tylko certyfikatom systemowym, chyba że zezwalają na certyfikaty użytkownika; niektóre stosują też pinning. Host przechodzi teraz bez odszyfrowania, tylko metadane.',
      certRejectedMissing: 'Aplikacja odrzuciła certyfikat HttpSapsan{r}: nie jest zainstalowany na telefonie, więc żadna aplikacja mu nie ufa. Zainstaluj go z HttpSapsan na telefonie. Host przechodzi teraz bez odszyfrowania, tylko metadane.',
      errUnreachable: 'Serwer nieosiągalny:{r}',
      errUpstream: 'Błąd połączenia z serwerem:{r}',
      errTimeout: 'Limit czasu połączenia',
      icClientGone: "Aplikacja przestała czekać, gdy żądanie było wstrzymane; nie zostało wysłane",
      icRepeatAborted: "Przerwane przez HttpSapsan: to samo żądanie przerwano przed chwilą",
      icStoppedBefore: "Przechwytywanie zatrzymało się, zanim żądanie zostało wstrzymane; nie zostało wysłane",
      icAborted: "Przerwane przez wstrzymanie HttpSapsan: żądanie nie zostało wysłane",
      icStoppedHeld: "Przechwytywanie zatrzymało się, gdy żądanie było wstrzymane; nie zostało wysłane",
      unitB: 'B',
      unitKB: 'KB',
      unitMB: 'MB',
      unitMs: 'ms',
      unitS: 's',
      tcpConn: 'Połączenie TCP',
      errShort: 'BŁĄD',
      selectHint: 'Wybierz żądanie, aby zobaczyć szczegóły',
      keysSelect: 'wybór',
      keysOpen: 'otwórz',
      keysSearch: 'szukaj',
      tabRequest: 'Żądanie',
      tabResponse: 'Odpowiedź',
      tabFrames: 'Ramki',
      copyUrl: 'Kopiuj URL',
      copyCurl: 'Kopiuj jako cURL',
      exportOne: 'Eksportuj HAR',
      close: 'Zamknij',
      gone: 'To żądanie już nie istnieje na telefonie.',
      unavailable: 'Niedostępne: HttpSapsan na telefonie jeszcze tego nie obsługuje. Zaktualizuj aplikację.',
      loadFailed: 'Nie udało się wczytać: {e}',
      loading: 'Wczytywanie…',
      connection: 'Połączenie',
      noTls: 'bez TLS',
      clientAddr: 'Klient {a}',
      serverAddr: 'Serwer {a}',
      kTiming: 'Czasy',
      timeSend: 'Wysyłanie',
      timeWait: 'Oczekiwanie',
      timeReceive: 'Odbieranie',
      connReused: 'Połączenie było już otwarte',
      started: 'Rozpoczęto',
      duration: 'Czas trwania',
      sentBytes: 'Wysłano: {n} B',
      receivedBytes: 'Odebrano: {n} B',
      error: 'Błąd',
      pinnedYes: 'Przypięte',
      st_active: 'W toku',
      st_done: 'Gotowe',
      st_error: 'Błąd',
      c1xx: 'Informacyjne',
      c2xx: 'Sukces',
      c3xx: 'Przekierowanie',
      c4xx: 'Błąd klienta',
      c5xx: 'Błąd serwera',
      requestLine: 'Wiersz żądania',
      query: 'Parametry zapytania',
      headers: 'Nagłówki',
      cookies: 'Cookies',
      body: 'Treść',
      noHeaders: 'Brak nagłówków',
      noResponse: 'Brak odpowiedzi',
      ndTunnel: 'To połączenie TLS przeszło bez odszyfrowania, więc jego nagłówki i treść nie są widoczne, tylko metadane. Zwykle aplikacja nie ufa certyfikatowi użytkownika; może też stosować pinning certyfikatów albo host jest na liście wykluczeń.',
      ndTunnelPinned: 'To połączenie TLS przeszło bez odszyfrowania, więc jego nagłówki i treść nie są widoczne, tylko metadane. Certyfikat jest w magazynie systemowym, więc aplikacja najpewniej stosuje pinning certyfikatów albo host jest na liście wykluczeń.',
      ndTunnelMissing: 'To połączenie TLS przeszło bez odszyfrowania, więc jego nagłówki i treść nie są widoczne, tylko metadane. Certyfikat HttpSapsan nie jest zainstalowany na telefonie, więc aplikacje mu nie ufają; host może też być na liście wykluczeń.',
      ndTls: 'Połączenie zostało odszyfrowane, ale nie przenosi HTTP, więc nie ma nagłówków do pokazania.',
      ndTcp: 'To zwykłe połączenie TCP, nie HTTP: zapisywany jest tylko jego rozmiar.',
      m_format: 'Format',
      m_tree: 'Drzewo',
      m_text: 'Tekst',
      m_hex: 'Hex',
      m_image: 'Obraz',
      m_proto: 'Protobuf',
      pbGuessed: 'Content-Type nie wskazuje na protobuf: treść jest odczytywana jako protobuf, bo daje się tak sparsować.',
      pbNoSchema: 'Bez schematu: tylko numery pól i typy wire.',
      pbMessage: 'Wiadomość {n}',
      pbFields: 'pola: {n}',
      pbTrailers: 'Trailery',
      pbCompressed: 'skompresowane, nie udało się rozpakować',
      pbFlag: 'protobuf',
      growing: 'nadal napływa',
      growingTitle: 'Odpowiedź nadal napływa: na razie {n}. Odśwież, aby zobaczyć resztę.',
      refreshBody: 'Odśwież',
      decoded: 'zdekodowano',
      truncated: 'przycięto',
      decodedTitle: 'Rozpakowano zgodnie z Content-Encoding',
      truncatedTitle: 'Telefon zachował tylko początek tej treści',
      emptyBody: 'Pusta treść',
      searchBody: 'Szukaj w treści',
      prevMatch: 'Poprzednie dopasowanie (Shift+Enter)',
      nextMatch: 'Następne dopasowanie (Enter)',
      hitsMore: 'jeszcze {n} poza widokiem',
      copyBody: 'Kopiuj treść',
      m_parts: 'Części',
      saveBody: 'Zapisz treść jako plik',
      savePart: 'Zapisz tę część',
      saveTrunc: 'Zapisano tylko początek: telefon zachował część tej treści',
      noParts: 'Nie znaleziono części tej treści multipart',
      moreBytes: '… jeszcze {n} B',
      moreItems: '… jeszcze {n}',
      bigPlain: 'Treść jest duża, więc jest wyświetlana bez podświetlania.',
      imageFailed: 'Nie można wyświetlić obrazu',
      items: 'elementy: {n}',
      keys: 'klucze: {n}',
      frames: 'Ramki: {n}',
      lastFrames: 'pokazano ostatnie: {n}',
      noFrames: 'Brak ramek',
      copied: 'Skopiowano',
      curlBodyFile: 'Skopiowano cURL. Treść binarną zapisz osobno w pliku body.bin',
      copyFailed: 'Nie udało się skopiować',
      curlNone: 'Brak cURL dla tego żądania',
      newRequest: 'Nowe żądanie',
      paneDetails: 'Szczegóły',
      noDrafts: 'Brak szkiców',
      replay: 'Powtórz',
      replayTitle: 'Wyślij to żądanie ponownie, bez zmian',
      clone: 'Klonuj',
      copyPrefix: 'Kopia',
      closeDraft: 'Zamknij szkic',
      tooManyDrafts: 'Najpierw usuń zbędne żądania w sekcji „Szkice” (maks. 50).',
      methodLabel: 'Metoda',
      customMethod: 'Inna…',
      methodPh: 'METODA',
      send: 'Wyślij',
      sending: 'Wysyłanie…',
      sentAs: 'Wysłano, żądanie #{n}',
      openSent: 'Otwórz',
      http1Only: 'Tylko HTTP/1.1',
      http1Title: 'Nie proponuj serwerowi HTTP/2',
      addParam: 'Dodaj parametr',
      addHeader: 'Dodaj nagłówek',
      addField: 'Dodaj pole',
      hName: 'Nazwa',
      hValue: 'Wartość',
      hKey: 'Klucz',
      hOn: 'Wysyłaj ten nagłówek',
      remove: 'Usuń',
      b_none: 'Brak',
      b_text: 'Tekst',
      b_json: 'JSON',
      b_form: 'Formularz',
      noBody: 'Żądanie nie ma treści',
      formatJson: 'Formatuj',
      jsonError: 'Nieprawidłowy JSON: {e}',
      jsonJump: ' (kliknij, aby przejść)',
      noCt: 'Brak nagłówka Content-Type.',
      addCt: 'Dodaj {v}',
      binBody: 'Treść binarna, {n} B (bez edycji)',
      binSent: 'Zostanie wysłana bez zmian.',
      dropBody: 'Usuń treść',
      b_mp: 'Formularz (multipart)',
      pickFile: 'Wybierz plik',
      pickFileTitle: 'Wyślij plik jako treść; możesz go też upuścić tutaj',
      fileTooBig: 'Plik jest za duży: limit to {n}.',
      fileReadErr: 'Nie udało się odczytać pliku.',
      fileBody: 'Plik {f}, {n} B',
      asText: 'Edytuj jako tekst',
      addTextField: 'Dodaj pole tekstowe',
      addFileField: 'Dodaj pole pliku',
      replaceFile: 'Zastąp',
      noFileName: 'bez nazwy pliku',
      mpAuto: 'Nagłówek Content-Type z boundary jest ustawiany automatycznie.',
      mpEmpty: 'Brak pól. Dodaj pole tekstowe lub pole pliku albo upuść tu pliki.',
      lostBody: 'Treść ({n} B) była za duża, by zachować ją po przeładowaniu strony.',
      bodyTrunc: 'Telefon zachował tylko początek przechwyconej treści: zostanie wysłana skrócona.',
      crlf: 'CRLF',
      crlfTitle: 'Wysyłaj podziały wierszy jako \\r\\n (wymagane przez multipart)',
      hostDiff: 'Nagłówek Host ({h}) różni się od hosta w URL ({u}).',
      clAuto: 'Content-Length ustawia telefon na podstawie treści.',
      hasCtrl: 'Zawiera niewidoczne znaki lub znaki zmieniające kierunek:',
      badMethod: 'Metoda może zawierać tylko litery łacińskie.',
      badUrl: 'URL musi zaczynać się od http:// lub https:// i zawierać host.',
      badUrlSpace: 'URL zawiera spację lub znak sterujący. Zakoduj go: spacja to %20.',
      badHost: 'Adres jest nieprawidłowy: sprawdź host i port.',
      varsNeedColl: 'Zmienne w podwójnych nawiasach klamrowych działają tylko w żądaniach z kolekcji.',
      hostH2: 'Przez HTTP/2 telefon bierze host z URL (:authority), więc ten nagłówek Host nie jest wysyłany. Zaznacz „Tylko HTTP/1.1”, aby go wysłać.',
      sendFailed: 'Nie udało się wysłać: {e}',
      sendBad: 'Telefon odrzucił żądanie: sprawdź metodę i URL.',
      sendTooBig: 'Żądanie jest za duże (ponad 48 MB).',
      sendForbidden: 'Odmowa (HTTP 403): otwórz tę stronę pod adresem, który pokazuje HttpSapsan.',
      sendHttp: 'Nie udało się wysłać (HTTP {n}).',
      replaying: 'Wysyłanie…',
      sentChip: 'Wysłane',
      typeAll: 'Wszystkie',
      ft_text: 'Tekst',
      ft_image: 'Obrazy',
      ft_media: 'Multimedia',
      ft_binary: 'Binarne',
      colType: 'Typ',
      kServer: 'Serwer',
      tlsYes: 'tak',
      // Intercept (held requests).
      icInd: { one: 'Tryb wstrzymywania · {n}', few: 'Tryb wstrzymywania · {n}', many: 'Tryb wstrzymywania · {n}', other: 'Tryb wstrzymywania · {n}' },
      auto_forward: 'przepuścić bez zmian',
      auto_synthetic: 'odrzucić z 502',
      auto_abort: 'zerwać połączenie',
      heldHead: 'Wstrzymane',
      heldHint: 'Kliknij żądanie, aby je zmienić przed wysłaniem',
      notifyBtn: 'Powiadomienia',
      notifyTitle: 'Pokazuj powiadomienie systemowe, gdy żądanie zostanie wstrzymane, a ta karta jest w tle',
      notifyGranted: 'Powiadomienia włączone.',
      notifyDenied: 'Powiadomienia dla tej strony są zablokowane w ustawieniach przeglądarki.',
      rulesBtn: 'Reguły',
      rulesTitle: 'Reguły wstrzymywania (tylko do odczytu: zmienia się je na telefonie)',
      forwardAll: 'Przepuść wszystkie',
      forwardAllTitle: 'Wyślij wszystkie wstrzymane żądania bez zmian',
      heldForward: 'Przepuść',
      heldDrop: 'Odrzuć',
      heldForwardTitle: 'Wyślij dalej bez zmian',
      heldDropTitle: 'Odpowiedz aplikacji 502 Bad Gateway; serwer nic nie dostanie',
      heldOpenTitle: 'Otwórz w edytorze, aby zmienić',
      secLeft: '{s} s',
      autoIn_forward: 'przepuszczenie za {s} s',
      autoIn_synthetic: 'odrzucenie za {s} s',
      autoIn_abort: 'zerwanie za {s} s',
      o_forwarded: 'przepuszczone',
      o_modified: 'przepuszczone ze zmianami',
      o_synthetic: 'odrzucone (odpowiedź {n})',
      o_aborted: 'połączenie zerwane',
      o_autoForwarded: 'przepuszczone przez minutnik',
      o_autoSynthetic: 'odrzucone przez minutnik (odpowiedź {n})',
      o_autoAborted: 'zerwane przez minutnik',
      o_clientGone: 'aplikacja przestała czekać',
      o_released: 'zwolnione bez zmian',
      o_notHeld: 'nie wstrzymane',
      o_repeatDropped: 'odrzucone jako powtórka',
      decidedPhone: 'Już zdecydowano na telefonie: {o}.',
      decidedWeb: 'Już zdecydowano w innej karcie: {o}.',
      decidedSystem: 'Już zdecydowano: {o}.',
      decidedReleased: 'Zwolnione bez zmian: tryb wstrzymywania wyłączono albo żądanie usunięto na telefonie.',
      heldSentUnchanged: 'Przepuszczone bez zmian: Twoje zmiany nie zostały wysłane. Zostają tutaj, można je wysłać jako kopię.',
      clientGone: 'Aplikacja już nie czeka na odpowiedź, więc żądanie nie zostało wysłane.',
      heldNoLonger: 'Żądanie nie jest już wstrzymane.',
      notHeldBecause: 'nie wstrzymane: {r}',
      nh_no_observer: 'nikt nie patrzył',
      nh_queue_full: 'za dużo żądań wstrzymanych naraz',
      nh_app_host_full: 'za dużo wstrzymanych dla tej aplikacji i hosta',
      nh_bytes_full: 'wstrzymane treści zajęły całą przydzieloną pamięć',
      nh_body_too_large: 'treść przekracza limit',
      nh_body_unbounded: 'treść nie ma znanego końca',
      nh_body_slow: 'treść napływała zbyt wolno',
      nh_excluded: 'ten typ nie jest wstrzymywany (gRPC, SSE, CONNECT)',
      by_phone: 'na telefonie',
      by_web: 'z przeglądarki',
      by_timer: 'przez minutnik',
      by_system: 'przez HttpSapsan',
      heldFor: 'wstrzymane {d}',
      notifHeld: 'Żądanie wstrzymane',
      rulesHead: 'Reguły wstrzymywania',
      rulesNone: 'Brak reguł: nic nie jest wstrzymywane.',
      ruleUnknownApp: 'nieznana aplikacja',
      ruleHold: 'Wstrzymuj',
      ruleSkip: 'Pomijaj',
      ruleAnyMethod: 'dowolna metoda',
      ruleAnyHost: 'dowolny host',
      ruleAnyApp: 'dowolna aplikacja',
      ruleHttpsOnly: 'tylko HTTPS',
      ruleOff: 'wyłączona',
      icTimer: 'Minutnik {s} s, potem: {a}',
      icQuic: 'QUIC jest zablokowany, gdy tryb wstrzymywania jest włączony, więc aplikacje przechodzą na TCP.',
      icNoQuic: 'QUIC nie jest zablokowany: żądania przez HTTP/3 przechodzą bez wstrzymania.',
      icReadOnly: 'Reguły zmienia się na telefonie.',
      icSwitch: 'Wstrzymywanie',
      releasedN: 'Przepuszczone: {n}',
      heldDone: 'Gotowe',
      heldInvalid: 'Telefon odrzucił zmianę: {e}',
      heldTab: 'Wstrzymane',
      heldHostFixed: 'Zmienić można tylko ścieżkę i query: schemat, host i port zostają bez zmian.',
      modForward: 'Zmień i przepuść',
      modForwardTitle: 'Wyślij dalej ze zmianami wprowadzonymi tutaj',
      drop502: 'Odrzuć (502)',
      dropAbort: 'Zerwij połączenie',
      extend15: '+15 s',
      extendTitle: 'Wstrzymaj o 15 s dłużej. Aplikacje na OkHttp zwykle rezygnują po około 7 s czekania, niezależnie od minutnika.',
      sendCopy: 'Wyślij kopię',
      sendCopyTitle: 'Wysyła obecną zawartość edytora jako nowe żądanie z telefonu',
      stHeld: 'pauza',
      openHeld: 'Otwórz w edytorze',
      kIntercept: 'Wstrzymywanie',
      origRequest: 'Pierwotne żądanie (przed zmianą)',
      // Mocks and rewrites.
      mkBtn: 'Mocki',
      mkBtnTitle: 'Mocki i przepisywanie: odpowiadanie zamiast serwera, zmiana żądań i odpowiedzi',
      mkTitle: 'Mocki i przepisywanie',
      mkInd: { one: 'Mocki: {n} reguła', few: 'Mocki: {n} reguły', many: 'Mocki: {n} reguł', other: 'Mocki: {n} reguły' },
      mkIndTitle: 'Reguły mocków są włączone i zmieniają ruch na żywo. Kliknij, aby je zobaczyć.',
      mkChip: 'Mocki',
      mkEnabled: 'Mocki włączone',
      mkEnabledTitle: 'Przełącznik wszystkich reguł. W odróżnieniu od wstrzymywania mocki zostają włączone, gdy przechwytywanie rusza ponownie.',
      mkStateOn: 'działają',
      mkStateIdle: 'żadna reguła nie jest włączona',
      mkStateOff: 'wyłączone',
      mkNew: 'Nowa reguła',
      mkNewRule: 'Nowa reguła',
      mkUnsaved: 'niezapisana',
      mkImport: 'Import',
      mkImportAdd: 'Importuj i dodaj do reguł',
      mkImportReplace: 'Importuj zamiast wszystkich reguł',
      mkExport: 'Eksportuj do JSON',
      mkEmpty: 'Nie ma jeszcze reguł. Utwórz nową albo otwórz żądanie i wybierz w jego menu „Utwórz mock z tej odpowiedzi”.',
      mkNoSel: 'Wybierz regułę po lewej',
      mkOrderHint: 'Kolejność ma znaczenie: dla każdego rodzaju zmian działa pierwsza włączona reguła, która pasuje.',
      mkNotHere: 'Reguły nigdy nie dotykają ruchu samego HttpSapsan, hostów pominiętych (bez odszyfrowania), handshake\'ów WebSocket ani CONNECT. Gdy mocki są włączone, QUIC jest blokowany i aplikacje używają TCP.',
      mkRuleOn: 'Reguła włączona',
      mkUp: 'W górę',
      mkDown: 'W dół',
      mkHitsTitle: 'Dopasowań: {n}. Ostatnio: {t}.',
      mkHitsNever: 'Jeszcze nie zadziałała.',
      mkShadowed: 'Nie działa: dla tych samych żądań wcześniej działa „{r}”',
      mkShadowedMock: 'Nie działa: na te żądania odpowiada mock „{r}”',
      mkBypass: 'W niektórych lub wszystkich aplikacjach te hosty przechodzą bez odszyfrowania (wykluczenie), więc reguła tam nie działa: {h}',
      mkName: 'Nazwa',
      mkNamePh: 'Opcjonalnie: widoczna na liście',
      mkAction: 'Co robi',
      act_mock: 'Podmień odpowiedź',
      act_rewriteResponse: 'Przepisz odpowiedź',
      act_rewriteRequest: 'Przepisz żądanie',
      actShort_mock: 'Mock',
      actShort_rewriteResponse: 'Odpowiedź',
      actShort_rewriteRequest: 'Żądanie',
      actHint_mock: 'HttpSapsan odpowiada sam: serwer nie jest wywoływany. Reguła wstrzymywania i tak najpierw zatrzymuje żądanie.',
      actHint_rewriteResponse: 'Żądanie idzie do serwera; jego odpowiedź jest zmieniana w drodze powrotnej.',
      actHint_rewriteRequest: 'Żądanie jest zmieniane przed wysłaniem do serwera. Wstrzymywanie i inne reguły widzą już zmienione żądanie.',
      mkMatch: 'Które żądania',
      mkHosts: 'Hosty',
      mkHostsPh: 'api.example.com, *.example.com (puste: dowolny host)',
      mkMethods: 'Metody',
      mkMethodsPh: 'GET, POST (puste: dowolna)',
      mkPath: 'Ścieżka',
      mkPathPrefix: 'zaczyna się od',
      mkPathGlob: 'maska z *',
      mkPathPh: '/v1/users (puste: dowolna ścieżka)',
      mkQuery: 'Parametr query',
      mkQueryName: 'Nazwa',
      mkQueryValue: 'Wartość (puste: dowolna, można *)',
      mkApps: 'Aplikacje',
      mkAppsPh: 'nazwy pakietów (puste: dowolna aplikacja; ? dla ruchu bez aplikacji)',
      mkAppsSeen: 'Dodaj aplikację z przechwycenia',
      mkAppsNone: 'W przechwyceniu nie ma jeszcze aplikacji.',
      mkResponse: 'Odpowiedź',
      mkRequest: 'Żądanie',
      mkStatus: 'Status',
      mkStatusKeep: 'bez zmian',
      mkStatusMockHint: 'Od 200 do 599; puste oznacza 200.',
      mkStatusHint: 'Od 200 do 599; puste zostawia status serwera.',
      mkHeadersHint: 'Content-Length ustawia HttpSapsan. Content-Type jest rozpoznawany z tekstu lub pliku, jeśli nie podano go tutaj.',
      mkHeaderOps: 'Zmiany nagłówków',
      mkOp: 'Zmiana',
      op_set: 'Ustaw',
      op_add: 'Dodaj',
      op_remove: 'Usuń',
      mkAddChange: 'Dodaj zmianę',
      mkHeaderOpsHint: 'Ustaw zastępuje wszystkie nagłówki o tej nazwie, Dodaj dokłada jeszcze jeden, Usuń je kasuje. Content-Length, Transfer-Encoding i nagłówki hop-by-hop ustawia HttpSapsan.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding i nagłówków hop-by-hop nie można zmienić.',
      mkMethod: 'Metoda',
      mkMethodKeep: 'bez zmian',
      mkNewPath: 'Nowa ścieżka',
      mkNewPathPh: '/v2/users (bez query; puste: bez zmian)',
      mkQueryOps: 'Zmiany parametrów query',
      mkAddParam: 'Dodaj parametr',
      bk_keep: 'Bez zmian',
      bk_empty: 'Puste',
      bk_inline: 'Tekst',
      bk_file: 'Plik',
      bk_findReplace: 'Znajdź i zamień',
      mkBodyEmpty: 'Odpowiedź bez treści.',
      mkBodyKeep: 'Treść idzie bez zmian.',
      mkInlineSize: '{s} z {n}',
      mkInlineOver: 'Ponad {n}: zapisz jako plik.',
      mkToFile: 'Zapisz jako plik',
      mkInlineHint: 'Wysyłane jako tekst UTF-8. Do danych binarnych i treści ponad 1 MB użyj pliku.',
      mkWholeHint: 'Zastępuje całą treść. Skompresowana odpowiedź idzie bez kompresji.',
      mkBinary: 'Treść binarna, {n}',
      mkReplaceText: 'Wszystkie reguły na telefonie zostaną zastąpione regułami z pliku, a pliki treści usuniętych reguł zostaną skasowane.',
      mkBinToText: 'Zastąp tekstem',
      mkPick: 'Wybierz plik',
      mkPickOther: 'Wybierz inny plik',
      mkDrop: 'albo upuść go tutaj (do {n})',
      mkUploading: 'Wysyłanie: {p}%',
      mkUploadFail: 'Nie udało się wysłać pliku: {e}',
      mkFileTooBig: 'Plik jest większy niż {n}.',
      mkNoSpace: 'Pliki treści zajmują już {n} na telefonie: najpierw usuń kilka reguł.',
      mkFileHint: 'Wysyłany z pamięci telefonu w miarę czytania, nigdy nie ładowany w całości. Content-Type i Content-Length pochodzą z pliku, jeśli nie podano ich wyżej.',
      mkUseFileType: 'Użyj typu pliku: {type}',
      mkFileReqHint: 'Wysyłany z pamięci telefonu zamiast treści żądania.',
      mkFind: 'Znajdź',
      mkReplace: 'Zamień na',
      mkRegex: 'Wyrażenie regularne',
      mkIgnoreCase: 'Bez rozróżniania wielkości liter',
      mkAddPair: 'Dodaj parę',
      mkFrHint: 'Skompresowane treści są rozpakowywane i wysyłane bez kompresji. Treści ponad {n} i strumienie (gRPC, SSE) przechodzą bez zmian. W wyrażeniu regularnym $1 wstawia pierwszą grupę.',
      mkDelay: 'Opóźnienie',
      mkDelayL: 'Opóźnienie przed odpowiedzią, sekundy',
      mkDelayHint: 'Od 0 do {n} s. Działa z każdym rodzajem reguły.',
      mkSave: 'Zapisz',
      mkSaved: 'Zapisano na telefonie.',
      mkRuleGone: 'Ta reguła została usunięta na telefonie. Zapisanie utworzy ją ponownie.',
      mkRevert: 'Cofnij zmiany',
      mkDelete: 'Usuń regułę',
      mkDelTitle: 'Usunąć regułę?',
      mkDelText: 'Reguła „{n}” zostanie usunięta z telefonu.',
      mkDelFile: 'Jej plik treści {f} też zostanie usunięty i nie da się go przywrócić.',
      mkDiscardTitle: 'Odrzucić zmiany?',
      mkDiscardText: 'Reguła w edytorze ma niezapisane zmiany.',
      mkDiscard: 'Odrzuć',
      mkReplaceTitle: 'Zastąpić wszystkie reguły?',
      mkReplaceOk: 'Zastąp',
      mkImported: 'Zaimportowano reguł: {n}.',
      mkMissing: 'Wyłączone, dopóki znów nie wybierzesz pliku treści: {ids}.',
      mkImportBad: 'Nie udało się zaimportować: {e}',
      mkErrRule: 'Reguła #{n}: {e}',
      mkFromFlow: 'Utwórz mock z tej odpowiedzi',
      mkFromReq: 'Utwórz mock',
      mkFromFlowNo: 'Nie można utworzyć mocka: {e}',
      tagMock: 'Mock',
      tagRewritten: 'Przepisane',
      tagMockTitle: 'Odpowiedział mock według reguły #{n}: serwer nie był wywołany',
      tagReqTitle: 'Żądanie przepisane regułą #{n}',
      tagRespTitle: 'Odpowiedź przepisana regułą #{n}',
      kMock: 'Mocki',
      tr_request: 'żądanie przepisane (#{n})',
      tr_mock: 'odpowiedział mock (#{n})',
      tr_response: 'odpowiedź przepisana (#{n})',
      tr_body: 'treść zmieniona',
      tr_delay: 'opóźnienie {d}',
      tr_skipped: 'reguła #{n} pominięta: {r}',
      sk_body_too_large: 'treść przekracza limit dla zmian',
      sk_body_slow: 'treść napływała zbyt wolno',
      sk_streaming: 'to strumień (gRPC, SSE)',
      sk_undecodable: 'nie udało się rozpakować treści',
      sk_file_missing: 'brak pliku treści',
      sk_bad_url: 'nie udało się złożyć nowego adresu URL',
      sk_client_body: 'nie udało się odczytać treści od aplikacji',
      origReqMock: 'Żądanie przed zmianą regułą #{n}',
      origRespMock: 'Odpowiedź przed zmianą regułą #{n}',
      mkSameBody: 'bez zmian',
      mkBodyNotKept: 'zmieniona (oryginał nie jest przechowywany)',
      me_name: 'nazwa jest dłuższa niż 200 znaków',
      me_delay: 'opóźnienie musi wynosić od 0 do 60 s',
      me_status: 'status musi być liczbą od 200 do 599',
      me_notHeader: '{h} nie jest nagłówkiem',
      me_headerName: 'nieprawidłowa nazwa nagłówka {h}',
      me_locked: 'nie można zmienić {h}: ustawia go HttpSapsan',
      me_headerValue: 'wartość nagłówka {h} zawiera podział wiersza lub niedozwolony znak',
      me_method: 'nieprawidłowa metoda {m}',
      me_newPath: 'nowa ścieżka musi zaczynać się od / i nie może zawierać query, spacji, cudzysłowów, nawiasów klamrowych, < > [ ] | \\ ^ ` ani znaków sterujących (zakoduj je przez %)',
      me_hostInvalid: 'to nie jest host: {h}. Wpisz nazwę w rodzaju api.example.com, bez https:// i ścieżki; port po dwukropku',
      me_pathStar: '„Zaczyna się od” porównuje tekst dosłownie, razem z *. Do maski wybierz „Maska z *”',
      me_replaceLong: 'tekst do znalezienia lub zamiany jest dłuższy niż 64 KB',
      me_inlineTotal: 'treści tekstowe wszystkich reguł zajmują razem ponad {n} MB: zapisz duże jako pliki',
      me_queryParam: 'parametr query zawiera znaki sterujące lub jest za długi',
      me_inline: 'treść tekstowa ma najwyżej 1 MB: użyj pliku',
      me_noFile: 'nie wybrano pliku treści',
      me_fileMissing: 'brak pliku treści: wybierz go ponownie',
      me_fileBig: 'plik treści jest większy niż 100 MB',
      me_frMock: 'mock odpowiada całą treścią: „Znajdź i zamień” służy do przepisywania',
      me_frPairs: '„Znajdź i zamień” wymaga od 1 do {n} par',
      me_frEmpty: 'pole „Znajdź” jest puste',
      me_regex: 'nieprawidłowe wyrażenie regularne: {e}',
      me_maxRules: 'najwyżej {n} reguł',
      me_notJson: 'to nie jest plik JSON',
      ff_noResp: 'żądanie nie ma odpowiedzi',
      ff_active: 'odpowiedź jeszcze się nie skończyła',
      ff_cut: 'telefon zachował tylko początek treści, więc nie da się jej skopiować w całości',
      ff_undecodable: 'nie udało się rozpakować treści odpowiedzi',
      requestsN: { one: '{n} żądanie', few: '{n} żądania', many: '{n} żądań', other: '{n} żądania' },
      shownRequestsN: { one: '{n} widoczne żądanie', few: '{n} widoczne żądania', many: '{n} widocznych żądań', other: '{n} widocznego żądania' },
      navTraffic: 'Ruch',
      navColls: 'Kolekcje',
      navDrafts: 'Szkice',
      segRequests: 'Żądania',
      tabParams: 'Parametry',
      keysSend: 'wyślij',
      closeTab: 'Zamknij kartę',
      closeOthers: 'Zamknij inne karty',
      changedMark: 'Zmienione',
      changedKept: 'Zmienione, oryginał zachowany',
      changedSaved: 'Zmienione, niezapisane',
      revert: 'Przywróć',
      keptDraft: 'Zachowano w szkicach',
      draftsHint: 'Tu zostają żądania, które piszesz lub zmieniasz, dopóki karta przeglądarki jest otwarta.',
      respEmpty: 'Odpowiedź pojawi się tu po wysłaniu żądania',
      layCol: 'Jedno pod drugim',
      layRow: 'Obok siebie',
      layNarrow: 'Za mało miejsca: poszerz okno',
      modeEdit: 'Edytuj',
      modeView: 'Podgląd',
      addCookie: 'Dodaj cookie',
      heldNone: 'Teraz nic nie jest zatrzymane',
      heldOff: 'Zatrzymywanie jest wyłączone',
      coNew: 'Nowa kolekcja',
      coImport: 'Importuj',
      coExport: 'Eksportuj do Postmana',
      coSearch: 'Szukaj w kolekcjach',
      coEmpty: 'Nie ma jeszcze kolekcji',
      coEmptyHint: 'Zapisuj żądania z ruchu albo upuść tu plik kolekcji Postmana. Kolekcje są przechowywane na telefonie.',
      coNewFolder: 'Nowy folder',
      coRename: 'Zmień nazwę',
      coVars: 'Zmienne',
      coVarsHint: 'W żądaniu można ich użyć jako {{name}}.',
      coAddVar: 'Dodaj zmienną',
      coVarsPick: 'Zaznaczone staną się zmiennymi kolekcji „{name}”. Wartości są już wzięte z żądań.',
      coVarsNone: 'Bez zmiennych',
      coVarInUrl: '{name} w URL',
      coVarUpdate: 'zostanie zmieniona',
      coVarsN: 'zmiennych: {n}',
      coVarTaken: 'Taka nazwa już istnieje',
      coExportTitle: 'Eksportować też wartości?',
      coExportText: 'Zmienne mogą zawierać tokeny i klucze. To, co zapisano w samych żądaniach, trafi do pliku bez zmian.',
      coExportWith: 'Z wartościami',
      coCreate: 'Utwórz',
      coDelQ: 'Usunąć „{c}”?',
      coDelColl: 'Kolekcja zostanie usunięta z telefonu: {n}. Tego nie można cofnąć.',
      coDelItem: 'Zostanie usunięte z kolekcji na telefonie razem z całą zawartością. Tego nie można cofnąć.',
      coImported: 'Zaimportowano „{c}”: {n}',
      coFailed: 'Telefon odmówił: {e}',
      coSaveTo: 'Zapisz w kolekcji',
      coSaveTitle: 'Zapisz w kolekcji',
      coReqName: 'Nazwa żądania',
      coWhich: 'Kolekcja',
      coNewOpt: 'Nowa kolekcja…',
      coAdded: 'Dodano do „{c}”: {n}',
      coSame: 'już były: {n}',
      coNoBody: 'bez pełnego body: {n}',
      coNothing: 'Nie ma tu żądań HTTP do zapisania',
      coSaved: 'Zapisano',
      coAuth: 'Autoryzacja: {a}',
      coNoValue: 'Brak wartości dla: {v}. Ustaw ją w zmiennych kolekcji.',
      coErrTooMany: 'Kolekcji może być najwyżej {n}. Najpierw usuń którąś.',
      coErrTooLarge: 'Kolekcja może mieć najwyżej {n} MB.',
      coErrTooManyItems: 'W kolekcji może być najwyżej {n} folderów i żądań.',
      coErrGone: 'Tej kolekcji już nie ma.',
      coErrItemGone: 'Tego elementu nie ma już w kolekcji.',
      coErrVarName: 'Nazwa nie może zawierać nawiasów klamrowych',
      coErrFormat: 'To nie jest kolekcja Postmana w formacie v2.1 lub v2.0.',
      coErrComplex: 'Plik kolekcji jest uszkodzony lub zbyt złożony.',
      coErrStorage: 'Nie udało się zapisać w pamięci telefonu. Sprawdź, czy jest wolne miejsce.',
      coErrNotJson: 'To nie jest plik kolekcji (oczekiwano JSON).',
      coVarDelText: 'Żądania, które bez niej nie zostaną wysłane: {n}',
      coChanged: 'Zastąpić żądanie na telefonie?',
      coChangedText: 'Zmieniono je po tym, jak ta karta je odczytała. Zapisanie wstawi na jego miejsce zawartość tej karty.',
      coFiles: 'Pliki nie są przechowywane w kolekcji Postmana: wybierz je ponownie przed wysłaniem.',
      navFinds: 'Problemy',
      navSteps: 'Kroki',
      stepsEmptyText: 'Na telefonie włącz zrzuty ekranu w Przeglądzie, naciśnij Start i korzystaj z aplikacji. Każdy krok pokaże ekran i żądania z tej chwili.',
      stepsEmptyTitle: 'Nie ma jeszcze kroków',
      stepN: 'Krok {n}',
      stepBefore: 'Przed',
      stepAfter: 'Po',
      stepBackgroundN: 'W tle: {n}',
      pictureProtected: 'Aplikacja nie pozwala nagrywać tego ekranu',
      pictureHidden: 'Aplikacji nie było na ekranie',
      pictureStopped: 'Nagrywanie ekranu było już zakończone',
      pictureGone: 'Usunięto, aby zwolnić miejsce',
      stepOnScreen: 'Co było na ekranie',
      stepsSelectedN: 'Wybrano: {n}',
      stepsSelectAll: 'Wybierz wszystkie',
      stepsDeleteTitle: { one: 'Usunąć {n} krok?', few: 'Usunąć {n} kroki?', many: 'Usunąć {n} kroków?', other: 'Usunąć {n} kroku?' },
      stepsDeleteText: 'Zrzuty też zostaną usunięte. Żądania pozostaną na liście.',
      report: 'Raport',
      reportReview: 'Do raportu trafi wszystko, co widać na tych zrzutach. Zamaluj to, czego inni nie powinni widzieć, albo usuń zrzut.',
      reportHide: 'Ukryj tokeny i hasła',
      reportHideOn: 'Imiona, adresy i inne dane osobowe w żądaniach pozostaną bez zmian.',
      reportHideOff: 'Każdy, kto otworzy raport, zobaczy tokeny i hasła i może dostać się na konto.',
      reportBodies: 'Treść żądań i odpowiedzi',
      reportPaint: 'Zamaluj',
      reportTakeOut: 'Usuń zrzut',
      reportPutBack: 'Przywróć',
      reportTakenOut: 'Zrzut usunięto',
      reportSave: 'Zapisz',
      reportHidden: 'ukryto',
      reportMessages: 'Wiadomości',
      goBack: 'Wstecz',
      goOn: 'Dalej',
      reportCut: 'Pokazano tylko początek, łącznie {size}',
      reportNoteHidden: 'Tokeny, hasła i pliki cookie są ukryte. Ten sam numer oznacza tę samą wartość.',
      reportNoteTime: 'Zrzuty i żądania dopasowano tylko według czasu: nie ma pewności, że wysłał je właśnie ten ekran.',
      choose: 'Wybierz',
      undo: 'Cofnij',
      done: 'Gotowe',
      reportPaintHint: 'Zaznacz prostokątem to, czego inni nie powinni widzieć.',
      reportTooBig: 'Raport jest za duży. Wybierz mniej kroków.',
      findingsOff: 'Wyszukiwanie problemów jest wyłączone w ustawieniach aplikacji.',
      findings: 'Problemy bezpieczeństwa',
      findingsNone: 'Nic nie znaleziono',
      findingsNoneText: 'Tu pojawią się wycieki i słabe miejsca z przechwyconych żądań.',
      findingsSaveFalse: 'Zapisz fałszywe do pliku',
      findingsNoFalse: 'Żaden problem nie jest jeszcze oznaczony jako fałszywy',
      findingsOpen: 'Otwarte',
      findingsConfirmed: 'Potwierdzone',
      findingsNoOpen: 'Brak otwartych problemów',
      findingsNoOpenText: 'Nowe pojawią się tutaj.',
      findingsNoConfirmed: 'Brak potwierdzonych problemów',
      findingsNoConfirmedText: 'Otwórz problem i naciśnij „Potwierdzony”, jeśli jest prawdziwy.',
      findingsNoFalseText: 'Otwórz problem i naciśnij „Fałszywy”, jeśli problemu nie ma.',
      findingCheck: 'sprawdź',
      findingConfirmed: 'Potwierdzony',
      findingFalse: 'Fałszywy',
      findingsFalse: 'Fałszywe',
      findingWhy: 'Czym to grozi',
      endpointsN: 'Endpointy ({n})',
      findingFix: 'Jak naprawić',
      findingRequests: 'Żądania z tym problemem',
      findingSave: 'Zapisz',
      findingSaved: 'Zapisano',
      findingSavedText: 'Zapisano razem z żądaniem. Problem zostanie w „Zapisanych problemach”, nawet jeśli usuniesz ruch.',
      findingsSaved: 'Zapisane problemy',
      findingUnsaveTitle: 'Usunąć zapisany problem?',
      findingUnsaveText: 'Zapisane z nim żądania też zostaną usunięte.',
      findingsSavedNone: 'Brak zapisanych problemów',
      findingsSavedNoneText: 'Otwórz problem i naciśnij „Zapisz”. Zostanie tutaj, nawet gdy zniknie jego żądanie, host lub aplikacja.',
      findingRequestHeader: 'Nagłówek żądania',
      findingResponseHeader: 'Nagłówek odpowiedzi',
      riskHigh: 'Wysoki',
      riskMedium: 'Średni',
      riskLow: 'Niski',
      findingsHigh: 'Wysokie',
      findingsMedium: 'Średnie',
      findingsLow: 'Niskie',
      bodyHint: 'Treść żądania',
      mockResponseBodyHint: 'Treść odpowiedzi',
      showValue: 'Pokaż wartość',
      hideValue: 'Ukryj wartość',
      fdSecretSent: 'Aplikacja wysyła tajny klucz {name}',
      fdSecretAnswer: 'Tajny klucz {name} w odpowiedzi',
      fdSecretWhy: 'Kto zobaczy ten ruch, może wziąć klucz i działać w imieniu usługi: czytać jej dane lub wydawać jej pieniądze.',
      fdSecretFix: 'Unieważnij klucz, wydaj nowy i trzymaj go tylko na serwerze.',
      fdTokenElsewhere: 'Token {host} trafia do innej witryny',
      fdTokenElsewhereWhy: 'Kto dostanie token, może zalogować się jako użytkownik.',
      fdTokenElsewhereFix: 'Wysyłaj token tylko do serwera, który go wydał.',
      fdPasswordUrl: 'Hasło w adresie URL',
      fdPasswordUrlWhy: 'Adresy zostają w dziennikach serwera, a z nimi hasło.',
      fdPasswordUrlFix: 'Wysyłaj hasło w treści żądania POST.',
      fdTokenUrl: 'Token dostępu w adresie URL',
      fdTokenUrlWhy: 'Adresy zostają w dziennikach i historii. Kto je tam przeczyta, wejdzie na konto.',
      fdTokenUrlFix: 'Wysyłaj token w nagłówku Authorization.',
      fdCleartextLogin: 'Logowanie bez szyfrowania',
      fdCleartextLoginWhy: 'Każdy w tej samej sieci Wi-Fi widzi hasło lub sesję i może zalogować się jako użytkownik.',
      fdCleartext: 'Żądania bez szyfrowania',
      fdCleartextWhy: 'Każdy w tej samej sieci Wi-Fi może je czytać i zmieniać.',
      fdPersonalClear: 'Dane osobowe bez szyfrowania',
      fdPersonalClearWhy: 'Każdy w tej samej sieci Wi-Fi może odczytać telefon, imię lub datę urodzenia użytkownika.',
      fdCleartextFix: 'Przejdź na HTTPS i wyłącz zwykły HTTP w aplikacji.',
      fdJwtUnsigned: 'Token bez podpisu',
      fdJwtGuessable: 'Token z łatwym do odgadnięcia kluczem: {key}',
      fdJwtForgeWhy: 'Każdy może zrobić taki token dla dowolnego użytkownika i się nim zalogować.',
      fdJwtForgeFix: 'Podpisuj tokeny długim losowym kluczem i odrzucaj te bez podpisu.',
      fdJwtLong: { one: 'Token jest ważny {n} dzień', few: 'Token jest ważny {n} dni', many: 'Token jest ważny {n} dni', other: 'Token jest ważny {n} dnia' },
      fdJwtForever: 'Token nigdy nie wygasa',
      fdJwtLongWhy: 'Skradziony token będzie działał przez cały ten czas.',
      fdJwtLongFix: 'Wydawaj tokeny na minuty lub godziny i odnawiaj je przez refresh token.',
      fdPasswordAnswer: 'Hasło w odpowiedzi',
      fdPasswordAnswerWhy: 'Serwer nie powinien zwracać hasła, nawet jako skrótu: skrót można złamać.',
      fdPasswordAnswerFix: 'Usuń to pole z odpowiedzi.',
      fdClientTrusted: 'Aplikacja sama ustawia „{field}”',
      fdClientTrustedWhy: 'Jeśli serwer w to wierzy, każdy może wstawić swoją wartość. Zmień ją w żądaniu i zobacz, co zrobi serwer.',
      fdClientTrustedFix: 'Obliczaj wartość na serwerze i ignoruj tę, która przyszła.',
      fdObjectId: 'Dostęp po numerze: {name}',
      fdObjectIdWhy: 'Jeśli serwer nie sprawdza właściciela, inny numer otworzy cudze dane. Sprawdź na dwóch własnych kontach.',
      fdObjectIdFix: 'Sprawdzaj na serwerze, czy wpis należy do użytkownika.',
      fdSharedLogin: 'Jeden login dla wszystkich: {login}',
      fdSharedLoginWhy: 'Aplikacja loguje się we własnym imieniu. Każdy może wyjąć to hasło z aplikacji i korzystać z serwera zamiast niej.',
      fdSharedLoginFix: 'Usuń hasło z aplikacji, zmień je na serwerze i dawaj dostęp każdemu użytkownikowi osobno.',
      fdUrlPhone: 'Numer telefonu w adresie URL',
      fdUrlEmail: 'E-mail w adresie URL',
      fdUrlPersonWhy: 'Adresy URL zostają w logach serwerów i proxy, a inny numer lub e-mail łatwo podstawić. Sprawdź na dwóch własnych kontach, co odpowie serwer.',
      fdUrlPersonFix: 'Wysyłaj to w treści żądania i sprawdzaj na serwerze, kto pyta.',
      fdLookupPhone: 'Wyszukiwanie osoby po numerze telefonu',
      fdLookupEmail: 'Wyszukiwanie osoby po e-mailu',
      fdLookupWhy: 'Jeśli serwer odpowiada na każdy numer lub adres, cudze dane można zebrać, próbując kolejnych. Sprawdź na dwóch własnych kontach.',
      fdLookupFix: 'Zwracaj tylko dane zalogowanego użytkownika.',
      fdServerError: 'Błąd zdradza szczegóły wewnętrzne: {what}',
      fdServerErrorWhy: 'Widać, jak zbudowany jest kod i baza danych, a to ułatwia atak.',
      fdServerErrorFix: 'Odpowiadaj ogólnym komunikatem, a szczegóły zostaw w dzienniku serwera.',
      fdDatabase: 'Adres bazy danych razem z hasłem',
      fdDatabaseWhy: 'Kto go zobaczy, może zalogować się do bazy i odczytać lub zmienić wszystko, jeśli baza jest otwarta z internetu.',
      fdDatabaseFix: 'Zmień hasło, trzymaj adres tylko na serwerze i zamknij bazę na połączenia z zewnątrz.',
      fdServerFile: 'Serwer wydaje własny plik: {what}',
      fdServerFileWhy: 'Pliki serwera nie są dla użytkowników. Jeden taki plik często oznacza, że można odczytać też inne, także z hasłami.',
      fdServerFileFix: 'Nie składaj ścieżek do plików z tego, co wysyła aplikacja, i sprawdź, czy kod jest wykonywany, a nie wysyłany jako tekst.',
      fdJavaObject: 'Aplikacja wysyła obiekt Java',
      fdJavaObjectWhy: 'Jeśli serwer rozpakuje go bez sprawdzenia, zmieniony obiekt może sprawić, że wykona cudzy kod.',
      fdJavaObjectFix: 'Wysyłaj proste dane, np. JSON. Jeśli obiekty Java są potrzebne, dopuść tylko znane klasy.',
      fdInternal: 'Adres wewnętrzny w odpowiedzi',
      fdInternalWhy: 'Widać, jak zbudowana jest sieć za serwerem.',
      fdInternalFix: 'Podawaj tylko adresy publiczne.',
      fdVersion: 'Serwer podaje swoją wersję: {version}',
      fdVersionWhy: 'Znane luki tej wersji łatwo znaleźć.',
      fdVersionFix: 'Ukryj wersję w ustawieniach serwera.',
      fdCard: 'Pełny numer karty w odpowiedzi',
      fdCardWhy: 'Kto dostanie odpowiedź, dostanie numer karty.',
      fdCardFix: 'Wysyłaj tylko cztery ostatnie cyfry.',
      fdTrackerEmail: 'Adres e-mail trafia do analityki',
      fdTrackerPhone: 'Numer telefonu trafia do analityki',
      fdTrackerLocation: 'Lokalizacja trafia do analityki',
      fdTrackerIban: 'Numer konta bankowego trafia do analityki',
      fdTrackerWhy: 'Inna firma dostaje dane osobowe użytkownika, często bez jego wiedzy.',
      fdTrackerFix: 'Nie wysyłaj ich lub zastąp losowym identyfikatorem.',
      secRulesTitle: 'Reguły bezpieczeństwa',
      secRulesNone: 'Brak reguł',
      rulesBuiltin: 'Reguły wbudowane',
      rulesBuiltinNote: 'Według tych reguł działa analizator. Nie można ich edytować, ale każdą można wyłączyć lub zrobić z niej własną.',
      ruleNotReported: 'Niski poziom: wyłączona, dopóki jej nie włączysz.',
      rulesSearchHint: 'Nazwa, id, wzorzec lub pole',
      ruleDeleted: 'Reguła usunięta',
      copyIt: 'Kopiuj',
      ruleMakeOwn: 'Utwórz własną na jej podstawie',
      rulesNoneText: 'Dodaj regułę lub zaimportuj udostępniony zestaw, aby sprawdzać ruch własnymi wzorcami.',
      ruleAdd: 'Dodaj regułę',
      ruleTitleLabel: 'Tytuł znaleziska',
      ruleLevel: 'Poziom',
      rulePatternKind: 'Dopasowanie',
      ruleContains: 'Zawiera',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Ignoruj wielkość liter',
      ruleWhere: 'Gdzie szukać',
      ruleWhereHint: 'Zostaw puste, aby szukać wszędzie.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'Nagłówki żądania',
      ruleWhereReqBody: 'Treść żądania',
      ruleWhereRespHeader: 'Nagłówki odpowiedzi',
      ruleWhereRespBody: 'Treść odpowiedzi',
      ruleHost: 'Host (opcjonalnie)',
      ruleMethod: 'Metoda (opcjonalnie)',
      ruleWhyLabel: 'Dlaczego to ważne (opcjonalnie)',
      ruleFixLabel: 'Jak naprawić (opcjonalnie)',
      ruleDelete: 'Usuń',
      ruleNeedsPattern: 'Reguła potrzebuje tytułu i wzorca',
      rulesMine: 'Moje reguły',
      rulesOnN: 'Włączone ({n})',
      rulesOffN: 'Wyłączone ({n})',
      rulesCount: 'włączone {on} z {n}',
      rulesShown: '{n} z {all}',
      rulesMoreN: 'Pokaż więcej ({n})',
      rulesSort: 'Sortowanie',
      rulesSortId: 'Według numeru',
      rulesSortName: 'Według nazwy',
      rulesSortLevel: 'Najpierw wysoki poziom',
      ruleBasedOn: 'Na podstawie {id}',
      ruleBasedOnText: 'Sprawdzenie jest takie samo jak we wbudowanej regule, razem z warunkami. Tytuł, poziom, host, metoda i listy poniżej są Twoje.',
      ruleWordsHint: 'Po przecinku. Puste: jak we wbudowanej regule.',
      ruleNeedsTitle: 'Reguła potrzebuje tytułu',
      ruleBuiltinOn: '{id} nadal działa i znajdzie to samo',
      ruleTurnOff: 'Wyłącz',
      rulesImport: 'Importuj',
      rulesExport: 'Eksportuj',
      rulesBadFile: 'Ten plik to nie lista reguł',
      rulesNoNew: 'Brak nowych reguł',
      rulesImported: { one: 'Dodano {n} regułę', few: 'Dodano {n} reguły', many: 'Dodano {n} reguł', other: 'Dodano {n} reguły' },
      allHostsN: 'Wszystkie ({n})',
      noMatches: 'Brak dopasowań',
      regexGroupUnclosed: 'Nawias ( nie jest zamknięty',
      regexGroupUnopened: 'Zbędny nawias )',
      regexClassUnclosed: 'Nawias [ nie jest zamknięty',
      regexNothingToRepeat: 'Nie ma przed nim nic do powtórzenia',
      regexLookAround: '(?=…), (?!…) i (?<=…) nie są obsługiwane',
      regexBackReference: 'Odwołania do grup, jak \\1, nie są obsługiwane',
      regexEscape: 'Nieznana sekwencja po \\',
      regexTooBig: 'Wzorzec jest zbyt duży',
      regexBad: 'Błąd w regex: {reason}',
      regexAt: '{what}, znak {n}',
    },
    ru: {
      loginTitle: 'Десктоп-режим',
      loginText: 'Введите 6-значный код из HttpSapsan на телефоне (Настройки → Десктоп-режим).',
      codeLabel: 'Код',
      signIn: 'Войти',
      codeLen: 'Код состоит из 6 цифр.',
      wrongCode: 'Неверный код. Осталось попыток: {n}.',
      wrongCodeNoN: 'Неверный код.',
      rotated: 'Код изменён после слишком большого числа неверных попыток. Возьмите новый код на телефоне.',
      sessionEnded: 'Сессия завершена. Чтобы войти снова, введите код с телефона.',
      tooMany: 'Слишком много попыток. Подождите минуту и повторите попытку.',
      loginFailed: 'Не удалось войти (HTTP {n}).',
      noConn: 'Нет связи с телефоном',
      connecting: 'Подключение…',
      capturing: 'Идёт перехват',
      stopped: 'Перехват остановлен',
      paused: 'Обновления приостановлены',
      liveTitle: 'В реальном времени: список обновляется по мере появления запросов',
      logout: 'Выйти',
      exportBtn: 'Экспорт',
      exportHar: 'Экспорт в HAR',
      harAll: 'Все запросы ({n})',
      harFiltered: 'Отфильтрованные ({n})',
      harPreparing: 'Подготовка HAR…',
      harFailed: 'Не удалось экспортировать в HAR',
      postmanNode: 'Экспорт в Postman…',
      postmanTitle: 'Экспорт в Postman',
      postmanName: 'Название коллекции',
      postmanPerEp: 'Один запрос на эндпоинт',
      postmanPerEpHint: 'Эндпоинт: одинаковые метод и путь; сохраняется последний вызов, а его ответ становится примером.',
      postmanWhat: '{what}: {n}',
      postmanAllWhat: 'Все запросы',
      postmanFilteredWhat: 'Отфильтрованные запросы',
      postmanPreparing: 'Подготовка коллекции Postman…',
      postmanFailed: 'Не удалось экспортировать в Postman',
      exportAction: 'Экспорт',
      cancel: 'Отмена',
      theme_phone: 'Тема: как в телефоне',
      theme_auto: 'Тема: как в системе',
      theme_light: 'Тема: светлая',
      theme_dark: 'Тема: тёмная',
      theme_warm: 'Тема: тёмная тёплая',
      theme_dracula: 'Тема: Дракула',
      appearance: 'Оформление: тема и язык',
      themeHead: 'Тема',
      themePhone: 'Как в телефоне',
      themeAuto: 'Как в системе',
      themeLight: 'Светлая',
      themeDark: 'Тёмная',
      themeWarm: 'Тёмная тёплая',
      themeDracula: 'Дракула',
      langHead: 'Язык',
      langAuto: 'Язык браузера',
      searchPh: 'Фильтр: метод, хост, путь, статус, приложение…',
      app: 'Приложение',
      noApp: 'Неизвестное приложение',
      sentApp: 'Отправлено из HttpSapsan',
      treeTitle: 'Приложения',
      treeSearch: 'Найти приложение, хост или эндпоинт',
      treeCollapse: 'Свернуть все',
      treeExpandAll: 'Развернуть все',
      treeNothing: 'Ничего не найдено',
      treeWaiting: 'Приложения появятся здесь вместе с их трафиком',
      treeFilter: 'Показать только это',
      treeUnfilter: 'Показать все',
      treeExpand: 'Развернуть',
      treeFold: 'Свернуть',
      copyName: 'Копировать имя',
      treeResize: 'Перетащите, чтобы изменить ширину дерева',
      moreActions: 'Другие действия',
      selectedN: 'выбрано: {n}',
      selectedWhat: 'Выбранные запросы',
      clearBtn: 'Очистить все запросы',
      deleteShown: 'Удалить показанные ({n})',
      deleteShownQ: 'Удалить {n}?',
      clearTitle: 'Очистить все запросы?',
      clearConfirm: 'Они исчезнут и на телефоне. Закреплённые запросы останутся.',
      clearAction: 'Очистить',
      cleared: 'Очищено',
      clearFailed: 'Не удалось очистить (HTTP {n}).',
      deleteTitle: 'Удалить запросы?',
      deleteConfirm: 'Будет удалено здесь и на телефоне: {n}.',
      deleteAction: 'Удалить',
      deleteOne: 'Удалить',
      deleteN: 'Удалить ({n})',
      deleted: 'Удалено',
      deletedN: 'Удалено: {n}',
      deleteFailed: 'Не удалось удалить (HTTP {n}).',
      wrapTitle: 'Переносить длинные строки',
      indentN: 'Отступ {n}',
      indentTitle: 'Отступ JSON: 2 или 4 пробела',
      highlightAll: 'Подсветить все',
      graphqlQuery: 'Запрос GraphQL',
      onlyDecrypted: 'Только расшифрованные',
      errors: 'Ошибки',
      reset: 'Сбросить',
      resetFilters: 'Сбросить фильтры',
      shownOf: '{a} из {b}',
      colApp: 'Приложение',
      colMethod: 'Метод',
      colStatus: 'Статус',
      colSize: 'Размер',
      pinned: 'Закреплённые',
      allRequests: 'Все запросы',
      waiting: 'Ожидание трафика…',
      waitingHint: 'Запустите перехват в HttpSapsan на телефоне: запросы будут появляться здесь по мере выполнения.',
      noMatch: 'Ничего не соответствует фильтру',
      noMatchHint: 'Скрыто фильтром запросов: {n}.',
      newAbove: '↑ новых: {n}',
      notDecrypted: 'Не расшифровано',
      metaOnly: 'Только метаданные',
      certRejectedPinned: 'Приложение отклонило сертификат HttpSapsan{r}, хотя он в системном хранилище: скорее всего, оно использует пиннинг сертификатов. Теперь хост идёт без расшифровки, только метаданные.',
      handshakeDropped: 'Приложение закрыло соединение во время рукопожатия TLS{r}, не отклонив сертификат. Браузеры часто так отменяют запросы; если приложение продолжит так делать на этом хосте, хост пойдёт без расшифровки.',
      certRejected: 'Приложение не доверяет сертификату HttpSapsan{r} в пользовательском хранилище. Начиная с Android 7 большинство приложений доверяют только системным сертификатам, если не разрешают пользовательские; некоторые ещё и используют пиннинг. Теперь хост идёт без расшифровки, только метаданные.',
      certRejectedMissing: 'Приложение отклонило сертификат HttpSapsan{r}: он не установлен на телефоне, поэтому ему не доверяет ни одно приложение. Установите его из HttpSapsan на телефоне. Теперь хост идёт без расшифровки, только метаданные.',
      errUnreachable: 'Сервер недоступен:{r}',
      errUpstream: 'Сбой связи с сервером:{r}',
      errTimeout: 'Тайм-аут подключения',
      icClientGone: "Приложение перестало ждать, пока запрос был удержан; он не отправлен",
      icRepeatAborted: "Оборвано HttpSapsan: такой же запрос только что оборвали",
      icStoppedBefore: "Захват остановился до удержания запроса; он не отправлен",
      icAborted: "Оборвано удержанием HttpSapsan: запрос не отправлен",
      icStoppedHeld: "Захват остановился, пока запрос был удержан; он не отправлен",
      unitB: 'Б',
      unitKB: 'КБ',
      unitMB: 'МБ',
      unitMs: 'мс',
      unitS: 'с',
      tcpConn: 'TCP-соединение',
      errShort: 'ERR',
      selectHint: 'Выберите запрос, чтобы увидеть подробности',
      keysSelect: 'выбор',
      keysOpen: 'открыть',
      keysSearch: 'поиск',
      tabRequest: 'Запрос',
      tabResponse: 'Ответ',
      tabFrames: 'Фреймы',
      copyUrl: 'Копировать URL',
      copyCurl: 'Копировать как cURL',
      exportOne: 'Экспорт в HAR',
      close: 'Закрыть',
      gone: 'Этого запроса больше нет на телефоне.',
      unavailable: 'Недоступно: HttpSapsan на телефоне пока это не поддерживает. Обновите его.',
      loadFailed: 'Не удалось загрузить: {e}',
      loading: 'Загрузка…',
      connection: 'Соединение',
      noTls: 'без TLS',
      clientAddr: 'Клиент {a}',
      serverAddr: 'Сервер {a}',
      kTiming: 'Время шагов',
      timeSend: 'Отправка',
      timeWait: 'Ожидание',
      timeReceive: 'Получение',
      connReused: 'Соединение уже было открыто',
      started: 'Начало',
      duration: 'Длительность',
      sentBytes: 'Отправлено: {n} Б',
      receivedBytes: 'Получено: {n} Б',
      error: 'Ошибка',
      pinnedYes: 'Закреплено',
      st_active: 'Выполняется',
      st_done: 'Готово',
      st_error: 'Ошибка',
      c1xx: 'Информационный',
      c2xx: 'Успех',
      c3xx: 'Перенаправление',
      c4xx: 'Ошибка клиента',
      c5xx: 'Ошибка сервера',
      requestLine: 'Строка запроса',
      query: 'Параметры запроса',
      headers: 'Заголовки',
      cookies: 'Cookie',
      body: 'Тело',
      noHeaders: 'Нет заголовков',
      noResponse: 'Ответа пока нет',
      ndTunnel: 'Это TLS-соединение прошло без расшифровки, поэтому его заголовки и тело не видны, только метаданные. Обычно приложение не доверяет пользовательскому сертификату; оно также может использовать пиннинг сертификатов, или хост в списке исключений.',
      ndTunnelPinned: 'Это TLS-соединение прошло без расшифровки, поэтому его заголовки и тело не видны, только метаданные. Сертификат в системном хранилище, поэтому приложение, скорее всего, использует пиннинг сертификатов, или хост в списке исключений.',
      ndTunnelMissing: 'Это TLS-соединение прошло без расшифровки, поэтому его заголовки и тело не видны, только метаданные. Сертификат HttpSapsan не установлен на телефоне, поэтому приложения ему не доверяют; хост также может быть в списке исключений.',
      ndTls: 'Соединение расшифровано, но в нём не HTTP, поэтому заголовков нет.',
      ndTcp: 'Это обычное TCP-соединение, не HTTP: записывается только его размер.',
      m_format: 'Формат',
      m_tree: 'Дерево',
      m_text: 'Текст',
      m_hex: 'Hex',
      m_image: 'Изображение',
      m_proto: 'Protobuf',
      pbGuessed: 'Content-Type не указывает на protobuf: тело прочитано как protobuf, потому что разбирается как он.',
      pbNoSchema: 'Без схемы: только номера полей и типы кодирования.',
      pbMessage: 'Сообщение {n}',
      pbFields: 'полей: {n}',
      pbTrailers: 'Трейлеры',
      pbCompressed: 'сжато, не удалось распаковать',
      pbFlag: 'protobuf',
      growing: 'ещё поступает',
      growingTitle: 'Ответ ещё поступает: пока {n}. Обновите, чтобы увидеть остальное.',
      refreshBody: 'Обновить',
      decoded: 'распаковано',
      truncated: 'обрезано',
      decodedTitle: 'Распаковано согласно Content-Encoding',
      truncatedTitle: 'Телефон сохранил только начало этого тела',
      emptyBody: 'Пустое тело',
      searchBody: 'Поиск в теле',
      prevMatch: 'Предыдущее совпадение (Shift+Enter)',
      nextMatch: 'Следующее совпадение (Enter)',
      hitsMore: 'ещё {n} в непоказанном',
      copyBody: 'Копировать тело',
      m_parts: 'Части',
      saveBody: 'Сохранить тело как файл',
      savePart: 'Сохранить эту часть',
      saveTrunc: 'Сохранено только начало: телефон сохранил часть этого тела',
      noParts: 'Не удалось найти части этого multipart-тела',
      moreBytes: '… ещё байт: {n}',
      moreItems: '… ещё {n}',
      bigPlain: 'Тело большое, поэтому показано без подсветки.',
      imageFailed: 'Не удаётся показать изображение',
      items: 'элементов: {n}',
      keys: 'ключей: {n}',
      frames: 'Фреймы: {n}',
      lastFrames: 'показаны последние {n}',
      noFrames: 'Фреймов пока нет',
      copied: 'Скопировано',
      curlBodyFile: 'cURL скопирован. Двоичное тело сохраните отдельно в файл body.bin',
      copyFailed: 'Не удалось скопировать',
      curlNone: 'Для этого запроса нет cURL',
      newRequest: 'Новый запрос',
      paneDetails: 'Подробности',
      noDrafts: 'Нет черновиков',
      replay: 'Повторить',
      replayTitle: 'Отправить этот запрос ещё раз без изменений',
      clone: 'Клонировать',
      copyPrefix: 'Копия',
      closeDraft: 'Закрыть черновик',
      tooManyDrafts: 'Сначала удалите лишние запросы в разделе «Черновики» (не больше 50).',
      methodLabel: 'Метод',
      customMethod: 'Другой…',
      methodPh: 'МЕТОД',
      send: 'Отправить',
      sending: 'Отправка…',
      sentAs: 'Отправлено, запрос №{n}',
      openSent: 'Открыть',
      http1Only: 'Только HTTP/1.1',
      http1Title: 'Не предлагать серверу HTTP/2',
      addParam: 'Добавить параметр',
      addHeader: 'Добавить заголовок',
      addField: 'Добавить поле',
      hName: 'Имя',
      hValue: 'Значение',
      hKey: 'Ключ',
      hOn: 'Отправлять этот заголовок',
      remove: 'Удалить',
      b_none: 'Нет',
      b_text: 'Текст',
      b_json: 'JSON',
      b_form: 'Форма',
      noBody: 'У запроса нет тела',
      formatJson: 'Форматировать',
      jsonError: 'Неверный JSON: {e}',
      jsonJump: ' (нажмите, чтобы перейти)',
      noCt: 'Нет заголовка Content-Type.',
      addCt: 'Добавить {v}',
      binBody: 'Двоичное тело, байт: {n} (не редактируется)',
      binSent: 'Отправляется как есть.',
      dropBody: 'Удалить тело',
      b_mp: 'Форма (multipart)',
      pickFile: 'Выбрать файл',
      pickFileTitle: 'Отправить файл как тело; его можно и перетащить сюда',
      fileTooBig: 'Файл слишком большой: лимит {n}.',
      fileReadErr: 'Не удалось прочитать файл.',
      fileBody: 'Файл {f}, байт: {n}',
      asText: 'Редактировать как текст',
      addTextField: 'Добавить текстовое поле',
      addFileField: 'Добавить файловое поле',
      replaceFile: 'Заменить',
      noFileName: 'без имени файла',
      mpAuto: 'Заголовок Content-Type с boundary ставится автоматически.',
      mpEmpty: 'Полей нет. Добавьте текстовое или файловое поле либо перетащите файлы сюда.',
      lostBody: 'Тело (байт: {n}) слишком большое, чтобы сохраниться после перезагрузки страницы.',
      bodyTrunc: 'Телефон сохранил только начало перехваченного тела: оно будет отправлено сокращённым.',
      crlf: 'CRLF',
      crlfTitle: 'Отправлять переводы строк как \\r\\n (нужно для multipart)',
      hostDiff: 'Заголовок Host ({h}) отличается от хоста в URL ({u}).',
      clAuto: 'Content-Length телефон задаёт сам по телу.',
      hasCtrl: 'Содержит невидимые символы или символы смены направления текста:',
      badMethod: 'Метод может содержать только латинские буквы.',
      badUrl: 'URL должен начинаться с http:// или https:// и содержать хост.',
      badUrlSpace: 'URL содержит пробел или управляющий символ. Закодируйте его: пробел записывается как %20.',
      badHost: 'Адрес неправильный: проверьте хост и порт.',
      varsNeedColl: 'Переменные в двойных скобках работают только в запросах коллекции.',
      hostH2: 'Через HTTP/2 телефон берёт хост из URL (:authority), поэтому этот заголовок Host не отправляется. Отметьте «Только HTTP/1.1», чтобы отправить его.',
      sendFailed: 'Не удалось отправить: {e}',
      sendBad: 'Телефон отклонил запрос: проверьте метод и URL.',
      sendTooBig: 'Запрос слишком большой (больше 48 МБ).',
      sendForbidden: 'Отказано (HTTP 403): откройте эту страницу по адресу, который показывает HttpSapsan.',
      sendHttp: 'Не удалось отправить (HTTP {n}).',
      replaying: 'Отправка…',
      sentChip: 'Отправленные',
      typeAll: 'Все',
      ft_text: 'Текст',
      ft_image: 'Картинки',
      ft_media: 'Медиа',
      ft_binary: 'Бинарные',
      colType: 'Тип',
      kServer: 'Сервер',
      tlsYes: 'да',
      // Intercept (held requests).
      icInd: { one: 'Режим удержания · {n}', few: 'Режим удержания · {n}', many: 'Режим удержания · {n}', other: 'Режим удержания · {n}' },
      auto_forward: 'пропустить без изменений',
      auto_synthetic: 'отклонить с 502',
      auto_abort: 'разорвать соединение',
      heldHead: 'Удержано',
      heldHint: 'Нажмите на запрос, чтобы изменить его до отправки',
      notifyBtn: 'Уведомления',
      notifyTitle: 'Показывать системное уведомление, когда запрос удержан, а эта вкладка в фоне',
      notifyGranted: 'Уведомления включены.',
      notifyDenied: 'Уведомления для этой страницы заблокированы в настройках браузера.',
      rulesBtn: 'Правила',
      rulesTitle: 'Правила удержания (только просмотр: меняются на телефоне)',
      forwardAll: 'Пропустить все',
      forwardAllTitle: 'Отправить все удержанные запросы без изменений',
      heldForward: 'Пропустить',
      heldDrop: 'Отклонить',
      heldForwardTitle: 'Отправить дальше без изменений',
      heldDropTitle: 'Ответить приложению 502 Bad Gateway; сервер ничего не получит',
      heldOpenTitle: 'Открыть в редакторе, чтобы изменить',
      secLeft: '{s} с',
      autoIn_forward: 'пропуск через {s} с',
      autoIn_synthetic: 'отказ через {s} с',
      autoIn_abort: 'разрыв через {s} с',
      o_forwarded: 'пропущено',
      o_modified: 'пропущено с изменениями',
      o_synthetic: 'отклонено (ответ {n})',
      o_aborted: 'соединение разорвано',
      o_autoForwarded: 'пропущено таймером',
      o_autoSynthetic: 'отклонено таймером (ответ {n})',
      o_autoAborted: 'разорвано таймером',
      o_clientGone: 'приложение перестало ждать',
      o_released: 'отпущено без изменений',
      o_notHeld: 'не удержано',
      o_repeatDropped: 'отклонено как повтор',
      decidedPhone: 'Уже решено на телефоне: {o}.',
      decidedWeb: 'Уже решено в другой вкладке: {o}.',
      decidedSystem: 'Уже решено: {o}.',
      decidedReleased: 'Отпущено без изменений: режим удержания выключили или запрос удалили на телефоне.',
      heldSentUnchanged: 'Пропущено без изменений: ваши правки не отправлены. Они остаются здесь, их можно отправить копией.',
      clientGone: 'Приложение больше не ждёт ответа, поэтому запрос не отправлен.',
      heldNoLonger: 'Запрос больше не удерживается.',
      notHeldBecause: 'не удержано: {r}',
      nh_no_observer: 'никто не смотрел',
      nh_queue_full: 'слишком много удержанных одновременно',
      nh_app_host_full: 'слишком много удержанных для этого приложения и хоста',
      nh_bytes_full: 'удержанные тела заняли всю выделенную память',
      nh_body_too_large: 'тело больше лимита',
      nh_body_unbounded: 'у тела нет известного конца',
      nh_body_slow: 'тело поступало слишком медленно',
      nh_excluded: 'такой тип не удерживается (gRPC, SSE, CONNECT)',
      by_phone: 'на телефоне',
      by_web: 'из веба',
      by_timer: 'таймером',
      by_system: 'самим HttpSapsan',
      heldFor: 'удержано {d}',
      notifHeld: 'Запрос удержан',
      rulesHead: 'Правила удержания',
      rulesNone: 'Правил пока нет: ничего не удерживается.',
      ruleUnknownApp: 'неизвестное приложение',
      ruleHold: 'Удерживать',
      ruleSkip: 'Пропускать',
      ruleAnyMethod: 'любой метод',
      ruleAnyHost: 'любой хост',
      ruleAnyApp: 'любое приложение',
      ruleHttpsOnly: 'только HTTPS',
      ruleOff: 'выключено',
      icTimer: 'Таймер {s} с, затем: {a}',
      icQuic: 'QUIC заблокирован, пока режим удержания включён: приложения переходят на TCP.',
      icNoQuic: 'QUIC не заблокирован: запросы по HTTP/3 проходят без удержания.',
      icReadOnly: 'Правила меняются на телефоне.',
      icSwitch: 'Режим удержания',
      releasedN: 'Пропущено: {n}',
      heldDone: 'Готово',
      heldInvalid: 'Телефон не принял изменение: {e}',
      heldTab: 'Удержано',
      heldHostFixed: 'Изменить можно только путь и query: схема, хост и порт остаются прежними.',
      modForward: 'Изменить и пропустить',
      modForwardTitle: 'Отправить дальше с изменениями, сделанными здесь',
      drop502: 'Отклонить (502)',
      dropAbort: 'Разорвать соединение',
      extend15: '+15 с',
      extendTitle: 'Удерживать ещё 15 с. Приложения на OkHttp обычно сдаются примерно через 7 с ожидания, что бы ни показывал таймер.',
      sendCopy: 'Отправить копию',
      sendCopyTitle: 'Отправляет то, что сейчас в редакторе, как новый запрос с телефона',
      stHeld: 'пауза',
      openHeld: 'Открыть в редакторе',
      kIntercept: 'Удержание',
      origRequest: 'Исходный запрос (до изменения)',
      // Mocks and rewrites.
      mkBtn: 'Моки',
      mkBtnTitle: 'Моки и перезапись: отвечать вместо сервера, менять запросы и ответы',
      mkTitle: 'Моки и перезапись',
      mkInd: { one: 'Моки: {n} правило', few: 'Моки: {n} правила', many: 'Моки: {n} правил', other: 'Моки: {n} правила' },
      mkIndTitle: 'Правила моков включены и меняют живой трафик. Нажмите, чтобы посмотреть.',
      mkChip: 'Моки',
      mkEnabled: 'Моки включены',
      mkEnabledTitle: 'Переключатель для всех правил. В отличие от удержания, моки не выключаются, когда захват начинается снова.',
      mkStateOn: 'действуют',
      mkStateIdle: 'ни одно правило не включено',
      mkStateOff: 'выключены',
      mkNew: 'Новое правило',
      mkNewRule: 'Новое правило',
      mkUnsaved: 'не сохранено',
      mkImport: 'Импорт',
      mkImportAdd: 'Импортировать и добавить к правилам',
      mkImportReplace: 'Импортировать вместо всех правил',
      mkExport: 'Экспортировать в JSON',
      mkEmpty: 'Правил пока нет. Создайте новое или откройте запрос и выберите в его меню «Создать мок из этого ответа».',
      mkNoSel: 'Выберите правило слева',
      mkOrderHint: 'Порядок важен: для каждого вида изменений действует первое включённое правило, которое совпало.',
      mkNotHere: 'Правила не действуют на трафик самого HttpSapsan, на хосты в обходе (там нет расшифровки), на рукопожатия WebSocket и CONNECT. Пока моки включены, QUIC заблокирован, и приложения переходят на TCP.',
      mkRuleOn: 'Правило включено',
      mkUp: 'Выше',
      mkDown: 'Ниже',
      mkHitsTitle: 'Срабатываний: {n}. Последний раз: {t}.',
      mkHitsNever: 'Ещё не срабатывало.',
      mkShadowed: 'Не действует: на те же запросы раньше срабатывает «{r}»',
      mkShadowedMock: 'Не действует: на эти запросы отвечает мок «{r}»',
      mkBypass: 'В некоторых или всех приложениях эти хосты идут без расшифровки (обход), поэтому правило там не действует: {h}',
      mkName: 'Название',
      mkNamePh: 'Необязательно: показывается в списке',
      mkAction: 'Что делает',
      act_mock: 'Подменить ответ',
      act_rewriteResponse: 'Переписать ответ',
      act_rewriteRequest: 'Переписать запрос',
      actShort_mock: 'Мок',
      actShort_rewriteResponse: 'Ответ',
      actShort_rewriteRequest: 'Запрос',
      actHint_mock: 'HttpSapsan отвечает сам, сервер не вызывается. Правило удержания всё равно сначала задерживает запрос.',
      actHint_rewriteResponse: 'Запрос идёт на сервер, а его ответ меняется на обратном пути.',
      actHint_rewriteRequest: 'Запрос меняется до отправки на сервер. Удержание и другие правила видят уже изменённый запрос.',
      mkMatch: 'Какие запросы',
      mkHosts: 'Хосты',
      mkHostsPh: 'api.example.com, *.example.com (пусто: любой хост)',
      mkMethods: 'Методы',
      mkMethodsPh: 'GET, POST (пусто: любой)',
      mkPath: 'Путь',
      mkPathPrefix: 'начинается с',
      mkPathGlob: 'маска с *',
      mkPathPh: '/v1/users (пусто: любой путь)',
      mkQuery: 'Query-параметр',
      mkQueryName: 'Название',
      mkQueryValue: 'Значение (пусто: любое, можно *)',
      mkApps: 'Приложения',
      mkAppsPh: 'имена пакетов (пусто: любое приложение; ? для трафика без приложения)',
      mkAppsSeen: 'Добавить приложение из захвата',
      mkAppsNone: 'В захвате пока нет приложений.',
      mkResponse: 'Ответ',
      mkRequest: 'Запрос',
      mkStatus: 'Статус',
      mkStatusKeep: 'без изменений',
      mkStatusMockHint: 'От 200 до 599; пусто означает 200.',
      mkStatusHint: 'От 200 до 599; пусто оставляет статус сервера.',
      mkHeadersHint: 'Content-Length ставит HttpSapsan. Content-Type определяется по тексту или файлу, если его не задали здесь.',
      mkHeaderOps: 'Изменения заголовков',
      mkOp: 'Изменение',
      op_set: 'Заменить',
      op_add: 'Добавить',
      op_remove: 'Убрать',
      mkAddChange: 'Добавить изменение',
      mkHeaderOpsHint: '«Заменить» ставит одно значение вместо всех заголовков с этим названием, «Добавить» добавляет ещё один, «Убрать» удаляет их. Content-Length, Transfer-Encoding и hop-by-hop заголовки ставит HttpSapsan.',
      mkReqHeadersHint: 'Host, Content-Length, Transfer-Encoding и hop-by-hop заголовки изменить нельзя.',
      mkMethod: 'Метод',
      mkMethodKeep: 'без изменений',
      mkNewPath: 'Новый путь',
      mkNewPathPh: '/v2/users (без query; пусто: без изменений)',
      mkQueryOps: 'Изменения query-параметров',
      mkAddParam: 'Добавить параметр',
      bk_keep: 'Без изменений',
      bk_empty: 'Пустое',
      bk_inline: 'Текст',
      bk_file: 'Файл',
      bk_findReplace: 'Найти и заменить',
      mkBodyEmpty: 'Ответ без тела.',
      mkBodyKeep: 'Тело идёт как есть.',
      mkInlineSize: '{s} из {n}',
      mkInlineOver: 'Больше {n}: сохраните как файл.',
      mkToFile: 'Сохранить как файл',
      mkInlineHint: 'Отправляется как текст в UTF-8. Для двоичных данных и тел больше 1 МБ используйте файл.',
      mkWholeHint: 'Заменяет всё тело. Сжатый ответ уходит несжатым.',
      mkBinary: 'Двоичное тело, {n}',
      mkReplaceText: 'Все правила на телефоне будут заменены правилами из файла, а файлы тел удалённых правил будут удалены.',
      mkBinToText: 'Заменить текстом',
      mkPick: 'Выбрать файл',
      mkPickOther: 'Выбрать другой файл',
      mkDrop: 'или перетащите его сюда (до {n})',
      mkUploading: 'Загрузка: {p}%',
      mkUploadFail: 'Не удалось загрузить файл: {e}',
      mkFileTooBig: 'Файл больше {n}.',
      mkNoSpace: 'Файлы тел на телефоне уже занимают {n}: сначала удалите несколько правил.',
      mkFileHint: 'Отправляется из хранилища телефона частями, целиком в память не читается. Content-Type и Content-Length берутся из файла, если их не задали выше.',
      mkUseFileType: 'Взять тип из файла: {type}',
      mkFileReqHint: 'Отправляется из хранилища телефона вместо тела запроса.',
      mkFind: 'Найти',
      mkReplace: 'Заменить на',
      mkRegex: 'Регулярное выражение',
      mkIgnoreCase: 'Без учёта регистра',
      mkAddPair: 'Добавить пару',
      mkFrHint: 'Сжатые тела распаковываются и уходят несжатыми. Тела больше {n} и потоки (gRPC, SSE) проходят без изменений. В регулярном выражении $1 вставляет первую группу.',
      mkDelay: 'Задержка',
      mkDelayL: 'Задержка перед ответом, секунды',
      mkDelayHint: 'От 0 до {n} с. Работает с любым видом правила.',
      mkSave: 'Сохранить',
      mkSaved: 'Сохранено на телефоне.',
      mkRuleGone: 'Это правило удалено на телефоне. Сохранение создаст его снова.',
      mkRevert: 'Отменить изменения',
      mkDelete: 'Удалить правило',
      mkDelTitle: 'Удалить правило?',
      mkDelText: 'Правило «{n}» будет удалено с телефона.',
      mkDelFile: 'Его файл тела {f} тоже удаляется, и вернуть его не получится.',
      mkDiscardTitle: 'Отбросить изменения?',
      mkDiscardText: 'В правиле в редакторе есть несохранённые изменения.',
      mkDiscard: 'Отбросить',
      mkReplaceTitle: 'Заменить все правила?',
      mkReplaceOk: 'Заменить',
      mkImported: 'Импортировано правил: {n}.',
      mkMissing: 'Выключены, пока снова не выбран файл тела: {ids}.',
      mkImportBad: 'Не удалось импортировать: {e}',
      mkErrRule: 'Правило #{n}: {e}',
      mkFromFlow: 'Создать мок из этого ответа',
      mkFromReq: 'Создать мок',
      mkFromFlowNo: 'Не удалось создать мок: {e}',
      tagMock: 'Мок',
      tagRewritten: 'Переписано',
      tagMockTitle: 'Ответил мок по правилу #{n}: сервер не вызывался',
      tagReqTitle: 'Запрос переписан правилом #{n}',
      tagRespTitle: 'Ответ переписан правилом #{n}',
      kMock: 'Моки',
      tr_request: 'запрос переписан (#{n})',
      tr_mock: 'ответил мок (#{n})',
      tr_response: 'ответ переписан (#{n})',
      tr_body: 'тело изменено',
      tr_delay: 'задержка {d}',
      tr_skipped: 'правило #{n} пропущено: {r}',
      sk_body_too_large: 'тело больше лимита для изменений',
      sk_body_slow: 'тело поступало слишком медленно',
      sk_streaming: 'это поток (gRPC, SSE)',
      sk_undecodable: 'тело не удалось распаковать',
      sk_file_missing: 'файла тела нет',
      sk_bad_url: 'не удалось собрать новый адрес',
      sk_client_body: 'не удалось прочитать тело от приложения',
      origReqMock: 'Запрос до изменения правилом #{n}',
      origRespMock: 'Ответ до изменения правилом #{n}',
      mkSameBody: 'без изменений',
      mkBodyNotKept: 'изменено (оригинал не хранится)',
      me_name: 'название длиннее 200 символов',
      me_delay: 'задержка должна быть от 0 до 60 с',
      me_status: 'статус должен быть числом от 200 до 599',
      me_notHeader: '{h} не является заголовком',
      me_headerName: 'неправильное название заголовка {h}',
      me_locked: '{h} изменить нельзя: его ставит HttpSapsan',
      me_headerValue: 'значение заголовка {h} содержит перенос строки или недопустимый символ',
      me_method: 'неправильный метод {m}',
      me_newPath: 'новый путь должен начинаться с / и не содержать query, пробелов, кавычек, фигурных скобок, < > [ ] | \\ ^ ` и управляющих символов (закодируйте их через %)',
      me_hostInvalid: 'это не хост: {h}. Введите имя вроде api.example.com, без https:// и пути; порт после двоеточия',
      me_pathStar: '«Начинается с» сравнивает текст как есть, вместе с *. Для маски выберите «Маска с *»',
      me_replaceLong: 'текст для поиска или замены длиннее 64 КБ',
      me_inlineTotal: 'текстовые тела всех правил вместе занимают больше {n} МБ: сохраните большие как файлы',
      me_queryParam: 'query-параметр содержит управляющие символы или слишком длинный',
      me_inline: 'текстовое тело не больше 1 МБ: используйте файл',
      me_noFile: 'файл тела не выбран',
      me_fileMissing: 'файла тела нет: выберите его снова',
      me_fileBig: 'файл тела больше 100 МБ',
      me_frMock: 'мок отвечает целым телом, а «Найти и заменить» предназначено для перезаписи',
      me_frPairs: 'для «Найти и заменить» нужно от 1 до {n} пар',
      me_frEmpty: 'поле «Найти» пустое',
      me_regex: 'неправильное регулярное выражение: {e}',
      me_maxRules: 'не больше {n} правил',
      me_notJson: 'это не JSON-файл',
      ff_noResp: 'у запроса нет ответа',
      ff_active: 'ответ ещё не завершился',
      ff_cut: 'телефон сохранил только начало тела, поэтому скопировать его целиком нельзя',
      ff_undecodable: 'тело ответа не удалось распаковать',
      requestsN: { one: '{n} запрос', few: '{n} запроса', many: '{n} запросов', other: '{n} запроса' },
      shownRequestsN: { one: '{n} показанный запрос', few: '{n} показанных запроса', many: '{n} показанных запросов', other: '{n} показанного запроса' },
      navTraffic: 'Трафик',
      navColls: 'Коллекции',
      navDrafts: 'Черновики',
      segRequests: 'Запросы',
      tabParams: 'Параметры',
      keysSend: 'отправить',
      closeTab: 'Закрыть вкладку',
      closeOthers: 'Закрыть остальные вкладки',
      changedMark: 'Изменено',
      changedKept: 'Изменено, оригинал сохранён',
      changedSaved: 'Изменено, не сохранено',
      revert: 'Вернуть',
      keptDraft: 'Сохранено в черновиках',
      draftsHint: 'Здесь остаются запросы, которые вы написали или изменили, пока открыта вкладка браузера.',
      respEmpty: 'Ответ появится здесь после отправки запроса',
      layCol: 'Друг под другом',
      layRow: 'Рядом',
      layNarrow: 'Мало места: расширьте окно',
      modeEdit: 'Изменить',
      modeView: 'Просмотр',
      addCookie: 'Добавить cookie',
      heldNone: 'Сейчас ничего не удерживается',
      heldOff: 'Удержание выключено',
      coNew: 'Новая коллекция',
      coImport: 'Импорт',
      coExport: 'Экспорт для Postman',
      coSearch: 'Поиск по коллекциям',
      coEmpty: 'Коллекций пока нет',
      coEmptyHint: 'Сохраняйте сюда запросы из трафика или перетащите файл коллекции Postman. Коллекции хранятся на телефоне.',
      coNewFolder: 'Новая папка',
      coRename: 'Переименовать',
      coVars: 'Переменные',
      coVarsHint: 'В запросе их можно вставить как {{name}}.',
      coAddVar: 'Добавить переменную',
      coVarsPick: 'Отмеченное станет переменными коллекции «{name}». Значения уже взяты из запросов.',
      coVarsNone: 'Без переменных',
      coVarInUrl: '{name} в URL',
      coVarUpdate: 'обновится',
      coVarsN: 'переменных: {n}',
      coVarTaken: 'Такое имя уже есть',
      coExportTitle: 'Экспортировать и значения?',
      coExportText: 'В переменных могут быть токены и ключи. То, что записано в самих запросах, попадёт в файл как есть.',
      coExportWith: 'Со значениями',
      coCreate: 'Создать',
      coDelQ: 'Удалить «{c}»?',
      coDelColl: 'Коллекция будет удалена с телефона: {n}. Отменить это нельзя.',
      coDelItem: 'Будет удалено из коллекции на телефоне вместе со всем содержимым. Отменить это нельзя.',
      coImported: 'Импортировано «{c}»: {n}',
      coFailed: 'Телефон отказал: {e}',
      coSaveTo: 'Сохранить в коллекцию',
      coSaveTitle: 'Сохранить в коллекцию',
      coReqName: 'Название запроса',
      coWhich: 'Коллекция',
      coNewOpt: 'Новая коллекция…',
      coAdded: 'Добавлено в «{c}»: {n}',
      coSame: 'уже были: {n}',
      coNoBody: 'без полного тела: {n}',
      coNothing: 'Здесь нет HTTP-запросов для сохранения',
      coSaved: 'Сохранено',
      coAuth: 'Авторизация: {a}',
      coNoValue: 'Нет значения для: {v}. Задайте его в переменных коллекции.',
      coErrTooMany: 'Коллекций может быть не больше {n}. Сначала удалите какую-нибудь.',
      coErrTooLarge: 'Коллекция может занимать не больше {n} МБ.',
      coErrTooManyItems: 'В коллекции может быть не больше {n} папок и запросов.',
      coErrGone: 'Этой коллекции больше нет.',
      coErrItemGone: 'Этого элемента в коллекции больше нет.',
      coErrVarName: 'В имени не может быть фигурных скобок',
      coErrFormat: 'Это не коллекция Postman формата v2.1 или v2.0.',
      coErrComplex: 'Файл коллекции повреждён или слишком сложный.',
      coErrStorage: 'Не удалось записать в память телефона. Проверьте, есть ли свободное место.',
      coErrNotJson: 'Это не файл коллекции (нужен JSON).',
      coVarDelText: 'Запросы, которые без неё не отправятся: {n}',
      coChanged: 'Заменить запрос на телефоне?',
      coChangedText: 'Его изменили после того, как эта вкладка его прочитала. Сохранение поставит на его место то, что в этой вкладке.',
      coFiles: 'Файлы в коллекции Postman не хранятся: выберите их снова перед отправкой.',
      navFinds: 'Находки',
      navSteps: 'Шаги',
      stepsEmptyText: 'На телефоне включите снимки экрана на «Обзоре», нажмите «Старт» и пользуйтесь приложением. Каждый шаг покажет экран и запросы того момента.',
      stepsEmptyTitle: 'Шагов пока нет',
      stepN: 'Шаг {n}',
      stepBefore: 'До',
      stepAfter: 'После',
      stepBackgroundN: 'В фоне: {n}',
      pictureProtected: 'Приложение не разрешает снимать этот экран',
      pictureHidden: 'Приложения не было на экране',
      pictureStopped: 'Съёмка уже остановилась',
      pictureGone: 'Удалено, чтобы освободить место',
      stepOnScreen: 'Что было на экране',
      stepsSelectedN: 'Выбрано: {n}',
      stepsSelectAll: 'Выбрать все',
      stepsDeleteTitle: { one: 'Удалить {n} шаг?', few: 'Удалить {n} шага?', many: 'Удалить {n} шагов?', other: 'Удалить {n} шага?' },
      stepsDeleteText: 'Снимки тоже удалятся. Запросы останутся в списке.',
      report: 'Отчёт',
      reportReview: 'В отчёт попадёт всё, что видно на снимках. Закрасьте то, чего не должны видеть другие, или уберите снимок.',
      reportHide: 'Скрыть токены и пароли',
      reportHideOn: 'Имена, адреса и другие личные данные в запросах останутся как есть.',
      reportHideOff: 'Кто откроет отчёт, увидит токены и пароли и сможет попасть в аккаунт.',
      reportBodies: 'Тела запросов и ответов',
      reportPaint: 'Закрасить',
      reportTakeOut: 'Убрать снимок',
      reportPutBack: 'Вернуть',
      reportTakenOut: 'Снимок убран',
      reportSave: 'Сохранить',
      reportHidden: 'скрыто',
      reportMessages: 'Сообщения',
      goBack: 'Назад',
      goOn: 'Далее',
      reportCut: 'Показано только начало, всего {size}',
      reportNoteHidden: 'Токены, пароли и cookie скрыты. Одинаковый номер означает одно и то же значение.',
      reportNoteTime: 'Снимки и запросы сопоставлены только по времени: нет уверенности, что их отправил именно этот экран.',
      choose: 'Выбрать',
      undo: 'Отменить',
      done: 'Готово',
      reportPaintHint: 'Обведите прямоугольником то, чего не должны видеть другие.',
      reportTooBig: 'Отчёт слишком большой. Выберите меньше шагов.',
      findingsOff: 'Поиск находок выключен в настройках приложения.',
      findings: 'Находки безопасности',
      findingsNone: 'Ничего не найдено',
      findingsNoneText: 'Здесь появятся утечки и слабые места из перехваченных запросов.',
      findingsSaveFalse: 'Сохранить ложные в файл',
      findingsNoFalse: 'Ложных находок пока нет',
      findingsOpen: 'Открытые',
      findingsConfirmed: 'Подтверждённые',
      findingsNoOpen: 'Открытых находок нет',
      findingsNoOpenText: 'Новые появятся здесь.',
      findingsNoConfirmed: 'Подтверждённых находок пока нет',
      findingsNoConfirmedText: 'Откройте находку и нажмите «Подтверждено», если уязвимость настоящая.',
      findingsNoFalseText: 'Откройте находку и нажмите «Ложная», если уязвимости нет.',
      findingCheck: 'проверить',
      findingConfirmed: 'Подтверждено',
      findingFalse: 'Ложная',
      findingsFalse: 'Ложные',
      findingWhy: 'Чем это опасно',
      endpointsN: 'Эндпоинты ({n})',
      findingFix: 'Как исправить',
      findingRequests: 'Запросы с этой находкой',
      findingSave: 'Сохранить',
      findingSaved: 'Сохранено',
      findingSavedText: 'Сохранено вместе с запросом. Находка останется в «Сохранённых находках», даже если удалить трафик.',
      findingsSaved: 'Сохранённые находки',
      findingUnsaveTitle: 'Удалить сохранённую находку?',
      findingUnsaveText: 'Вместе с ней удалятся сохранённые запросы.',
      findingsSavedNone: 'Сохранённых находок нет',
      findingsSavedNoneText: 'Откройте находку и нажмите «Сохранить». Она останется здесь, даже если исчезнет её запрос, хост или приложение.',
      findingRequestHeader: 'Заголовок запроса',
      findingResponseHeader: 'Заголовок ответа',
      riskHigh: 'Высокий',
      riskMedium: 'Средний',
      riskLow: 'Низкий',
      findingsHigh: 'Высокие',
      findingsMedium: 'Средние',
      findingsLow: 'Низкие',
      bodyHint: 'Тело запроса',
      mockResponseBodyHint: 'Тело ответа',
      showValue: 'Показать значение',
      hideValue: 'Скрыть значение',
      fdSecretSent: 'Приложение отправляет секретный ключ {name}',
      fdSecretAnswer: 'Секретный ключ {name} в ответе',
      fdSecretWhy: 'Кто увидит этот трафик, сможет взять ключ и действовать от имени сервиса: читать его данные или тратить его деньги.',
      fdSecretFix: 'Отзовите ключ, выпустите новый и держите его только на сервере.',
      fdTokenElsewhere: 'Токен {host} уходит на другой сайт',
      fdTokenElsewhereWhy: 'Кто получит токен, сможет войти как пользователь.',
      fdTokenElsewhereFix: 'Отправляйте токен только серверу, который его выдал.',
      fdPasswordUrl: 'Пароль в адресе',
      fdPasswordUrlWhy: 'Адреса остаются в журналах сервера, а вместе с ними и пароль.',
      fdPasswordUrlFix: 'Отправляйте пароль в теле запроса POST.',
      fdTokenUrl: 'Токен доступа в адресе',
      fdTokenUrlWhy: 'Адреса остаются в журналах и истории. Кто прочитает их там, попадёт в аккаунт.',
      fdTokenUrlFix: 'Отправляйте токен в заголовке Authorization.',
      fdCleartextLogin: 'Вход без шифрования',
      fdCleartextLoginWhy: 'Любой в той же сети Wi-Fi видит пароль или сессию и может войти как пользователь.',
      fdCleartext: 'Запросы без шифрования',
      fdCleartextWhy: 'Любой в той же сети Wi-Fi может их читать и менять.',
      fdPersonalClear: 'Личные данные без шифрования',
      fdPersonalClearWhy: 'Любой в той же сети Wi-Fi может прочитать телефон, имя или дату рождения пользователя.',
      fdCleartextFix: 'Перейдите на HTTPS и отключите обычный HTTP в приложении.',
      fdJwtUnsigned: 'Токен без подписи',
      fdJwtGuessable: 'Токен с ключом, который легко угадать: {key}',
      fdJwtForgeWhy: 'Любой может сделать такой токен для любого пользователя и войти с ним.',
      fdJwtForgeFix: 'Подписывайте токены длинным случайным ключом и не принимайте токены без подписи.',
      fdJwtLong: { one: 'Токен действует {n} день', few: 'Токен действует {n} дня', many: 'Токен действует {n} дней', other: 'Токен действует {n} дня' },
      fdJwtForever: 'Токен действует бессрочно',
      fdJwtLongWhy: 'Украденный токен будет работать всё это время.',
      fdJwtLongFix: 'Выдавайте токены на минуты или часы и обновляйте их через refresh token.',
      fdPasswordAnswer: 'Пароль в ответе',
      fdPasswordAnswerWhy: 'Сервер не должен возвращать пароль, даже в виде хеша: хеш можно подобрать.',
      fdPasswordAnswerFix: 'Уберите это поле из ответа.',
      fdClientTrusted: 'Приложение само задаёт «{field}»',
      fdClientTrustedWhy: 'Если сервер этому верит, любой подставит своё значение. Измените его в запросе и посмотрите, что сделает сервер.',
      fdClientTrustedFix: 'Считайте значение на сервере и не учитывайте то, что пришло.',
      fdObjectId: 'Доступ по номеру: {name}',
      fdObjectIdWhy: 'Если сервер не проверяет владельца, другой номер откроет чужие данные. Проверьте на двух своих аккаунтах.',
      fdObjectIdFix: 'Проверяйте на сервере, что запись принадлежит пользователю.',
      fdSharedLogin: 'Один логин на всех: {login}',
      fdSharedLoginWhy: 'Приложение входит от своего имени. Любой может достать этот пароль из приложения и работать с сервером вместо него.',
      fdSharedLoginFix: 'Уберите пароль из приложения, смените его на сервере и давайте доступ каждому пользователю отдельно.',
      fdUrlPhone: 'Номер телефона в адресе запроса',
      fdUrlEmail: 'Почта в адресе запроса',
      fdUrlPersonWhy: 'Адреса запросов остаются в логах серверов и прокси, а номер или почту легко подменить. Проверьте на двух своих аккаунтах, что ответит сервер.',
      fdUrlPersonFix: 'Передавайте это в теле запроса, а на сервере проверяйте, кто спрашивает.',
      fdLookupPhone: 'Поиск человека по номеру телефона',
      fdLookupEmail: 'Поиск человека по почте',
      fdLookupWhy: 'Если сервер отвечает на любой номер или адрес, чужие данные можно собрать перебором. Проверьте на двух своих аккаунтах.',
      fdLookupFix: 'Отдавайте только данные вошедшего пользователя.',
      fdServerError: 'Ошибка выдаёт внутренние детали: {what}',
      fdServerErrorWhy: 'Видно, как устроены код и база данных, а это облегчает атаку.',
      fdServerErrorFix: 'Отвечайте общим сообщением, а детали оставляйте в журнале сервера.',
      fdDatabase: 'Адрес базы данных вместе с паролем',
      fdDatabaseWhy: 'Кто его увидит, сможет войти в базу и прочитать или изменить всё, если база открыта из интернета.',
      fdDatabaseFix: 'Смените пароль, держите адрес только на сервере и закройте базу от внешних подключений.',
      fdServerFile: 'Сервер отдаёт собственный файл: {what}',
      fdServerFileWhy: 'Файлы сервера не предназначены для пользователей. Один такой файл часто означает, что можно прочитать и другие, в том числе с паролями.',
      fdServerFileFix: 'Не составляйте путь к файлу из того, что прислало приложение, и проверьте, что код выполняется, а не отдаётся как текст.',
      fdJavaObject: 'Приложение отправляет объект Java',
      fdJavaObjectWhy: 'Если сервер распаковывает его без проверки, изменённый объект может заставить его выполнить чужой код.',
      fdJavaObjectFix: 'Отправляйте простые данные, например JSON. Если объекты Java нужны, разрешите только известные классы.',
      fdInternal: 'Внутренний адрес в ответе',
      fdInternalWhy: 'Видно, как устроена сеть за сервером.',
      fdInternalFix: 'Отдавайте только публичные адреса.',
      fdVersion: 'Сервер называет свою версию: {version}',
      fdVersionWhy: 'Известные уязвимости этой версии легко найти.',
      fdVersionFix: 'Скройте версию в настройках сервера.',
      fdCard: 'Полный номер карты в ответе',
      fdCardWhy: 'Кто получит ответ, получит и номер карты.',
      fdCardFix: 'Отправляйте только последние четыре цифры.',
      fdTrackerEmail: 'Email уходит в аналитику',
      fdTrackerPhone: 'Номер телефона уходит в аналитику',
      fdTrackerLocation: 'Геолокация уходит в аналитику',
      fdTrackerIban: 'Номер банковского счёта уходит в аналитику',
      fdTrackerWhy: 'Другая компания получает личные данные пользователя, часто без его ведома.',
      fdTrackerFix: 'Не отправляйте их или замените случайным идентификатором.',
      secRulesTitle: 'Правила безопасности',
      secRulesNone: 'Правил пока нет',
      rulesBuiltin: 'Встроенные правила',
      rulesBuiltinNote: 'По этим правилам работает анализатор. Изменить их нельзя, но любое можно выключить или сделать на его основе своё.',
      ruleNotReported: 'Низкий уровень: выключено, пока вы не включите.',
      rulesSearchHint: 'Название, id, шаблон или поле',
      ruleDeleted: 'Правило удалено',
      copyIt: 'Копировать',
      ruleMakeOwn: 'Сделать своё на его основе',
      rulesNoneText: 'Добавь правило или импортируй чужой набор, чтобы проверять трафик по своим шаблонам.',
      ruleAdd: 'Добавить правило',
      ruleTitleLabel: 'Название находки',
      ruleLevel: 'Уровень',
      rulePatternKind: 'Совпадение',
      ruleContains: 'Содержит',
      ruleRegex: 'Regex',
      ruleIgnoreCase: 'Игнорировать регистр',
      ruleWhere: 'Где искать',
      ruleWhereHint: 'Оставь пустым, чтобы искать везде.',
      ruleWhereUrl: 'URL',
      ruleWhereReqHeader: 'Заголовки запроса',
      ruleWhereReqBody: 'Тело запроса',
      ruleWhereRespHeader: 'Заголовки ответа',
      ruleWhereRespBody: 'Тело ответа',
      ruleHost: 'Хост (необязательно)',
      ruleMethod: 'Метод (необязательно)',
      ruleWhyLabel: 'Почему это важно (необязательно)',
      ruleFixLabel: 'Как исправить (необязательно)',
      ruleDelete: 'Удалить',
      ruleNeedsPattern: 'Правилу нужны название и шаблон',
      rulesMine: 'Мои правила',
      rulesOnN: 'Включённые ({n})',
      rulesOffN: 'Выключенные ({n})',
      rulesCount: 'включено {on} из {n}',
      rulesShown: '{n} из {all}',
      rulesMoreN: 'Показать ещё ({n})',
      rulesSort: 'Сортировка',
      rulesSortId: 'По номеру',
      rulesSortName: 'По названию',
      rulesSortLevel: 'Сначала высокий уровень',
      ruleBasedOn: 'На основе {id}',
      ruleBasedOnText: 'Проверка та же, что и у встроенного правила, вместе с условиями. Название, уровень, хост, метод и списки ниже ваши.',
      ruleWordsHint: 'Через запятую. Пусто: как во встроенном правиле.',
      ruleNeedsTitle: 'Правилу нужно название',
      ruleBuiltinOn: '{id} тоже включено и найдёт то же самое',
      ruleTurnOff: 'Выключить',
      rulesImport: 'Импорт',
      rulesExport: 'Экспорт',
      rulesBadFile: 'Это не список правил',
      rulesNoNew: 'Новых правил нет',
      rulesImported: { one: 'Добавлено {n} правило', few: 'Добавлено {n} правила', many: 'Добавлено {n} правил', other: 'Добавлено {n} правила' },
      allHostsN: 'Все ({n})',
      noMatches: 'Нет совпадений',
      regexGroupUnclosed: 'Скобка ( не закрыта',
      regexGroupUnopened: 'Лишняя скобка )',
      regexClassUnclosed: 'Скобка [ не закрыта',
      regexNothingToRepeat: 'Перед знаком повтора ничего нет',
      regexLookAround: '(?=…), (?!…) и (?<=…) не поддерживаются',
      regexBackReference: 'Ссылки на группы, например \\1, не поддерживаются',
      regexEscape: 'Неизвестная последовательность после \\',
      regexTooBig: 'Шаблон слишком большой',
      regexBad: 'Ошибка в regex: {reason}',
      regexAt: '{what}, символ {n}',
    },
  };

  // Each language's name in itself, for the menus. A language shows up there only once it has
  // texts in L.
  const LANG_NAMES = {
    en: 'English', uk: 'Українська', es: 'Español', 'pt-BR': 'Português (Brasil)', de: 'Deutsch',
    fr: 'Français', tr: 'Türkçe', id: 'Bahasa Indonesia', pl: 'Polski', ru: 'Русский',
  };

  // The language: as in the browser (auto), or chosen here (kept in localStorage, not sensitive).
  // It can change at any time (setLang): t() always reads the current one.
  const LANGS = ['auto', ...Object.keys(L)];
  let langPref = 'auto';
  try { const v = localStorage.getItem('hs.lang'); if (LANGS.includes(v)) langPref = v; } catch { /* storage may be off */ }
  // For "auto", the browser's languages in their order: the same language and region ("pt-BR"),
  // else the same language, else English.
  function langOf(v) {
    if (v !== 'auto') return v;
    const have = Object.keys(L);
    for (const b of navigator.languages || [navigator.language || '']) {
      if (!b) continue;
      const exact = have.find((k) => k.toLowerCase() === b.toLowerCase());
      if (exact) return exact;
      const base = b.split('-')[0].toLowerCase();
      const same = have.find((k) => k.split('-')[0] === base);
      if (same) return same;
    }
    return 'en';
  }
  // Numbers and dates: English as in the US, Ukrainian as in Ukraine, the rest by the code itself.
  const localeOf = (lang) => ({ en: 'en-US', uk: 'uk-UA' })[lang] || lang;
  let LANG = langOf(langPref);
  let LOCALE = localeOf(LANG);
  // The language choices of the menus: the browser's, then each language under its own name.
  const langChoices = () => [['auto', t('langAuto')], ...Object.keys(L).map((k) => [k, LANG_NAMES[k] || k])];

  // A connection seen without its content: a plain TCP one, a TLS one that went through without
  // decryption (metadata only), or one that is not HTTP.
  function ndLabel(protocol) {
    return protocol === 'TCP' ? t('tcpConn') : protocol === 'TLS tunnel' ? t('metaOnly') : t('notDecrypted');
  }
  // The core's errors are in English; the refused certificate is explained in the page's
  // language, with its likely reason: pinning when the core says the CA was in the system store,
  // a missing certificate when it was in no store, otherwise the user store.
  const CERT_REJECTED = 'The app rejected the HttpSapsan certificate';
  // A handshake the app dropped without refusing the certificate (proxy.rs HANDSHAKE_DROPPED).
  const HANDSHAKE_DROPPED = 'The app closed the connection during the TLS handshake without refusing the certificate';
  function errText(e) {
    if (typeof e === 'string' && e.startsWith(HANDSHAKE_DROPPED)) {
      const m = /\(([^)]*)\)/.exec(e);
      return t('handshakeDropped', { r: m ? ` (${vis(m[1])})` : '' });
    }
    if (typeof e === 'string' && e.startsWith(CERT_REJECTED)) {
      const m = /\(([^)]*)\)/.exec(e);
      const key =
        e.includes('although it is in the system store') ? 'certRejectedPinned'
        : e.includes('it is not installed') ? 'certRejectedMissing' : 'certRejected';
      return t(key, { r: m ? ` (${vis(m[1])})` : '' });
    }
    // The same core errors the app translates (T.flowError in app/lib/l10n.dart).
    if (typeof e === 'string' && e.startsWith(ERR_UNREACHABLE)) return t('errUnreachable', { r: vis(e.slice(ERR_UNREACHABLE.length)) });
    if (typeof e === 'string' && e.startsWith(ERR_UPSTREAM)) return t('errUpstream', { r: vis(e.slice(ERR_UPSTREAM.length)) });
    if (e === ERR_TIMEOUT) return t('errTimeout');
    const icKey = IC_ERRORS[e];
    if (icKey) return t(icKey);
    return vis(e);
  }
  const ERR_UNREACHABLE = 'Cannot reach the server:';
  const ERR_UPSTREAM = 'Upstream:';
  const ERR_TIMEOUT = 'Connect timeout';
  // The core's intercept errors (intercept.rs), by text: the key of each translation.
  const IC_ERRORS = {
    "The app stopped waiting while the request was held; it was not sent": 'icClientGone',
    "Aborted by HttpSapsan: the same request was aborted moments ago": 'icRepeatAborted',
    "Capture stopped before the request could be held; it was not sent": 'icStoppedBefore',
    "Aborted by HttpSapsan intercept: the request was not sent": 'icAborted',
    "Capture stopped while the request was held; it was not sent": 'icStoppedHeld',
  };
  const text = (key) => (L[LANG] && Object.hasOwn(L[LANG], key) ? L[LANG][key] : Object.hasOwn(L.en, key) ? L.en[key] : undefined);
  const fill = (s, vars) => (vars ? s.replace(/\{(\w+)\}/g, (m, k) => (k in vars ? String(vars[k]) : m)) : s);
  function t(key, vars) {
    const s = text(key);
    return typeof s === 'string' ? fill(s, vars) : key;
  }
  let nf = new Intl.NumberFormat(LOCALE);
  const num = (n) => nf.format(n);
  // n with exactly d digits after the language's decimal separator: "1.5" in English, "1,5" in French.
  const fixedFormats = {};
  function fixed(n, d) {
    const k = LOCALE + '/' + d;
    fixedFormats[k] ??= new Intl.NumberFormat(LOCALE, { minimumFractionDigits: d, maximumFractionDigits: d });
    return fixedFormats[k].format(n);
  }
  let pr = new Intl.PluralRules(LOCALE);
  // A counted text: the form for n by the language's rules (one, few, many, other), {n} as num(n).
  function plural(key, n, vars) {
    const forms = text(key);
    return fill(forms[pr.select(n)] ?? forms.other, { n: num(n), ...vars });
  }
  const requestsN = (n) => plural('requestsN', n);

  // ---------- DOM helpers ----------

  const $ = (id) => document.getElementById(id);
  function h(tag, cls, text) {
    const e = document.createElement(tag);
    if (cls) e.className = cls;
    if (text != null) e.textContent = text;
    return e;
  }
  function icon(name) { return $('i-' + name).content.firstElementChild.cloneNode(true); }
  function btn(label, cls, onClick, ico) {
    const b = h('button', 'btn ' + (cls || ''));
    b.type = 'button';
    if (ico) b.append(icon(ico));
    if (label) b.append(h('span', null, label));
    if (onClick) b.addEventListener('click', onClick);
    return b;
  }

  // Invisible and direction-changing characters can hide or reorder text in a hostile flow:
  // show them as \u escapes. The body variant keeps tabs and line breaks.
  const CTRL = /[\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2060-\u2064\u2066-\u2069\ufeff]/g;
  const CTRL_BODY = /[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f\u200e\u200f\u202a-\u202e\u2066-\u2069]/g;
  const escCh = (c) => '\\u' + c.charCodeAt(0).toString(16).padStart(4, '0');
  const vis = (s) => (s == null ? '' : String(s).replace(CTRL, escCh));
  const visBody = (s) => s.replace(CTRL_BODY, escCh);

  // ---------- Formatting ----------

  function fmtSize(b) {
    if (b == null) return '';
    if (b < 1024) return num(b) + ' ' + t('unitB');
    if (b < 1048576) return fixed(b / 1024, 1) + ' ' + t('unitKB');
    return fixed(b / 1048576, 1) + ' ' + t('unitMB');
  }
  function fmtDur(ms) {
    if (ms == null) return '';
    if (ms < 1000) return num(ms) + ' ' + t('unitMs');
    return fixed(ms / 1000, ms < 10000 ? 2 : 1) + ' ' + t('unitS');
  }
  const p2 = (n) => String(n).padStart(2, '0');
  function fmtTime(ms) {
    const d = new Date(ms);
    return `${p2(d.getHours())}:${p2(d.getMinutes())}:${p2(d.getSeconds())}.${String(d.getMilliseconds()).padStart(3, '0')}`;
  }
  function fmtDateTime(ms) {
    const d = new Date(ms);
    return `${d.getFullYear()}-${p2(d.getMonth() + 1)}-${p2(d.getDate())} ${fmtTime(ms)}`;
  }
  function stamp() {
    const d = new Date();
    return `${d.getFullYear()}${p2(d.getMonth() + 1)}${p2(d.getDate())}-${p2(d.getHours())}${p2(d.getMinutes())}${p2(d.getSeconds())}`;
  }

  const REASONS = {
    100: 'Continue', 101: 'Switching Protocols', 200: 'OK', 201: 'Created', 202: 'Accepted', 203: 'Non-Authoritative Information',
    204: 'No Content', 206: 'Partial Content', 301: 'Moved Permanently', 302: 'Found', 303: 'See Other', 304: 'Not Modified',
    307: 'Temporary Redirect', 308: 'Permanent Redirect', 400: 'Bad Request', 401: 'Unauthorized', 402: 'Payment Required',
    403: 'Forbidden', 404: 'Not Found', 405: 'Method Not Allowed', 406: 'Not Acceptable', 408: 'Request Timeout', 409: 'Conflict',
    410: 'Gone', 411: 'Length Required', 412: 'Precondition Failed', 413: 'Content Too Large', 414: 'URI Too Long',
    415: 'Unsupported Media Type', 416: 'Range Not Satisfiable', 418: 'I\'m a teapot', 421: 'Misdirected Request',
    422: 'Unprocessable Content', 425: 'Too Early', 426: 'Upgrade Required', 428: 'Precondition Required', 429: 'Too Many Requests',
    431: 'Request Header Fields Too Large', 451: 'Unavailable For Legal Reasons', 500: 'Internal Server Error', 501: 'Not Implemented',
    502: 'Bad Gateway', 503: 'Service Unavailable', 504: 'Gateway Timeout', 505: 'HTTP Version Not Supported',
  };
  const METHOD_CLS = { GET: 'm-get', POST: 'm-post', PUT: 'm-put', PATCH: 'm-patch', DELETE: 'm-delete' };
  const TONE = { '1xx': 't-neu', '2xx': 't-ok', '3xx': 't-warn', '4xx': 't-bad', '5xx': 't-bad', err: 't-bad', '': 't-neu' };
  const PROTO_SHORT = { WebSocket: 'WS', 'TLS tunnel': 'TLS', TCP: 'TCP' };
  const methodCls = (m) => METHOD_CLS[m] || 'm-other';

  function statusClass(f) {
    if (f.state === 'error') return 'err';
    const s = f.status;
    if (typeof s !== 'number') return '';
    if (s >= 500) return '5xx';
    if (s >= 400) return '4xx';
    if (s >= 300) return '3xx';
    if (s >= 200) return '2xx';
    if (s >= 100) return '1xx';
    return '';
  }
  function statusText(f) {
    if (f.state === 'error') return t('errShort');
    if (typeof f.status === 'number') return String(f.status);
    return f.state === 'active' ? '···' : '—';
  }
  function portSuffix(f) {
    const p = f.port;
    if (!p || (p === 443 && f.scheme === 'https') || (p === 80 && f.scheme === 'http')) return '';
    if ((p === 443 || p === 80) && !f.method) return '';
    return ':' + p;
  }

  // ---------- Kind of content ----------
  //
  // What a flow carries, for the type filter and the icon in the list: from the response's
  // Content-Type, and from the extension of the path when there is none or it says only "bytes"
  // (octet-stream: images and media are often served so). WebSocket and connections seen without
  // their content are kinds of their own.

  const KINDS = ['json', 'html', 'xml', 'text', 'js', 'css', 'image', 'media', 'binary', 'ws'];
  const KIND_EXT = {};
  for (const [k, list] of Object.entries({
    json: 'json map geojson har webmanifest',
    html: 'html htm xhtml shtml',
    xml: 'xml rss atom xsd xsl plist',
    js: 'js mjs cjs jsx',
    css: 'css',
    image: 'png jpg jpeg gif webp avif svg ico bmp heic heif tif tiff jxl',
    media: 'mp4 m4v webm mov mkv avi mp3 m4a aac ogg oga ogv opus wav flac m3u8 mpd ts m4s',
    text: 'txt csv tsv md log vtt srt yaml yml ini conf',
    binary: 'bin dat pb woff woff2 ttf otf eot pdf zip gz tgz br zst 7z rar apk dex so wasm jar',
  })) for (const e of list.split(' ')) KIND_EXT[e] = k;
  // Types that say nothing about the content: the extension decides, else it is binary.
  const CT_GENERIC = new Set(['application/octet-stream', 'binary/octet-stream', 'application/binary', 'application/unknown',
    'application/x-unknown', 'application/download', 'application/force-download', '*/*']);
  const CT_JS = new Set(['javascript', 'x-javascript', 'ecmascript', 'x-ecmascript', 'jscript', 'livescript']);
  const CT_MEDIA = new Set(['application/vnd.apple.mpegurl', 'application/x-mpegurl', 'application/dash+xml', 'application/ogg',
    'application/mp4', 'application/vnd.ms-sstr+xml']);
  const CT_TEXT = new Set(['application/x-www-form-urlencoded', 'application/graphql', 'application/yaml', 'application/x-yaml',
    'application/toml', 'application/csv', 'application/sql', 'application/x-sh', 'application/rtf']);
  function kindOfCt(ct) {
    const m = String(ct).toLowerCase().split(';')[0].trim();
    const slash = m.indexOf('/');
    if (slash < 1) return '';
    const type = m.slice(0, slash), sub = m.slice(slash + 1);
    // json as a word of the subtype: json, vnd.api+json, x-amz-json-1.1, json5, ndjson, geo+json.
    if (/(^|[.+-])json([.+-]|\d|$)/.test(sub) || /^(x-)?(nd|geo)?json(l|-seq|-stream)?$/.test(sub)) return 'json';
    if (m === 'text/html' || m === 'application/xhtml+xml') return 'html';
    if (type === 'image') return 'image';
    if (type === 'audio' || type === 'video' || CT_MEDIA.has(m)) return 'media';
    if (sub === 'xml' || sub.endsWith('+xml')) return 'xml';
    if ((type === 'application' || type === 'text') && CT_JS.has(sub)) return 'js';
    if (m === 'text/css') return 'css';
    if (type === 'text' || CT_TEXT.has(m)) return 'text';
    if (type === 'application' || type === 'font' || type === 'multipart' || type === 'model') return 'binary';
    return '';
  }
  function kindOfPath(path) {
    const p = String(path || '').split(/[?#]/)[0];
    const m = /\.([A-Za-z0-9]{1,12})$/.exec(p.slice(p.lastIndexOf('/') + 1));
    return m ? KIND_EXT[m[1].toLowerCase()] || '' : '';
  }
  // '' when nothing tells (no response yet, no type, an unknown one).
  function kindOf(f) {
    if (f.protocol === 'WebSocket') return 'ws';
    if (!f._http) return f.protocol === 'TCP' ? 'tcp' : 'tunnel';
    const ct = f.contentType ? String(f.contentType) : '';
    const generic = !ct || CT_GENERIC.has(ct.toLowerCase().split(';')[0].trim());
    // A type of an unknown kind (an odd top-level type, a malformed one) falls back to the path too.
    if (!generic) return kindOfCt(ct) || kindOfPath(f.path);
    return kindOfPath(f.path) || (ct ? 'binary' : '');
  }
  const KIND_NAME = { json: 'JSON', html: 'HTML', xml: 'XML', js: 'JavaScript', css: 'CSS', ws: 'WebSocket' };
  function kindName(k) {
    if (KIND_NAME[k]) return KIND_NAME[k];
    if (k === 'tunnel') return t('notDecrypted');
    if (k === 'tcp') return t('tcpConn');
    if (k === 'err') return t('error');
    return k ? t('ft_' + k) : '';
  }
  // ---------- Elements ----------

  const els = {
    login: $('login'), code: $('code'), loginErr: $('login-err'), loginBtn: $('login-btn'),
    shell: $('shell'), conn: $('conn'), connText: $('conn-text'), connCount: $('conn-count'),
    harBtn: $('har-btn'), harMenu: $('har-menu'), harAll: $('har-all'), harFiltered: $('har-filtered'),
    pmAll: $('pm-all'), pmFiltered: $('pm-filtered'),
    themeBtn: $('theme-btn'), logoutBtn: $('logout-btn'), newReqBtn: $('new-req-btn'),
    rail: $('rail'), panel: $('panel'), splitter: $('splitter'), work: $('work'),
    vTraffic: $('v-traffic'), trafficSeg: $('traffic-seg'), listPane: $('list-pane'), treePane: $('tree-pane'),
    treeCollapse: $('tree-collapse'), treeQ: $('tree-q'),
    tScroller: $('tree-scroller'), tSpacer: $('tree-spacer'), tWin: $('tree-win'), treeEmpty: $('tree-empty'),
    pop: $('pop'), toast: $('toast'),
    clearBtn: $('clear-btn'), cfDlg: $('cf-dlg'), cfTitle: $('cf-title'), cfText: $('cf-text'), cfOk: $('cf-ok'), cfCancel: $('cf-cancel'),
    pmDlg: $('pm-dlg'), pmWhat: $('pm-what'), pmName: $('pm-name'), pmPer: $('pm-per'), pmOk: $('pm-ok'), pmCancel: $('pm-cancel'),
    q: $('q'), typeBtn: $('type-btn'), methodBtn: $('method-btn'), statusBtn: $('status-btn'), resetFilters: $('reset-filters'),
    scope: $('scope'), scopeT: $('scope-t'), count: $('count'),
    scroller: $('scroller'), spacer: $('spacer'), win: $('win'),
    listEmpty: $('list-empty'), listEmptyT: $('list-empty-t'), listEmptyS: $('list-empty-s'), listEmptyBtn: $('list-empty-btn'),
    newAbove: $('new-above'),
    dtabsBar: $('dtabs-bar'), dtabs: $('dtabs'), dtabAdd: $('dtab-add'),
    wEmpty: $('w-empty'), wMain: $('w-main'), wTop: $('w-top'), wSplit: $('w-split'), wReq: $('w-req'), wSplitter: $('w-splitter'),
    reqTabs: Array.from(document.querySelectorAll('#req-tabs .tab')), reqBody: $('req-body'),
    tabs: Array.from(document.querySelectorAll('#det-tabs .tab')), detBody: $('det-body'), respSum: $('resp-sum'),
    langLogin: $('lang-login'), footHost: $('foot-host'), footSend: $('foot-send'),
    held: $('held'), heldT: $('held-t'), heldSw: $('held-sw'), heldKeys: $('held-keys'), heldMore: $('held-more'), heldN: $('held-n'), heldOn: $('held-on'), heldBar: $('held-bar'), heldBarT: $('held-bar-t'),
    heldNotify: $('held-notify'), heldRules: $('held-rules'), heldAll: $('held-all'), heldList: $('held-list'), heldEmpty: $('held-empty'), hcard: $('hcard'), hcardSay: $('hcard-say'),
    vColls: $('v-colls'), coNew: $('co-new'), coImport: $('co-import'), coSearch: $('co-search'), coQ: $('co-q'), coList: $('co-list'), coEmpty: $('co-empty'),
    coDlg: $('co-dlg'), coTitle: $('co-title'), coForm: $('co-form'), coOk: $('co-ok'), coCancel: $('co-cancel'),
    vFinds: $('v-finds'), fiN: $('fi-n'), fiBtn: $('fi-n').parentElement, fiRules: $('fi-rules'), fiMore: $('fi-more'), fiBack: $('fi-back'), fiTitle: $('fi-title'), fiKept: $('fi-kept'), fiTabBox: $('fi-tabs'), fiTabs: Array.from(document.querySelectorAll('#fi-tabs .tab')), fiChips: $('fi-chips'), fiList: $('fi-list'), fiEmpty: $('fi-empty'), infoPane: $('info-pane'),
    vSteps: $('v-steps'), spBtn: $('sp-btn'), spTop: $('sp-top'), spList: $('sp-list'), spEmpty: $('sp-empty'), spDlg: $('sp-dlg'), spDTitle: $('sp-d-title'), spDHint: $('sp-d-hint'), spDBtns: $('sp-d-btns'), spStage: $('sp-stage'),
    ruDlg: $('ru-dlg'), ruTitle: $('ru-title'), ruMore: $('ru-more'), ruX: $('ru-x'), ruNew: $('ru-new'), ruSort: $('ru-sort'), ruQ: $('ru-q'), ruChips: $('ru-chips'), ruList: $('ru-list'), ruEd: $('ru-ed'),
    vDrafts: $('v-drafts'), draftN: $('draft-n'), drList: $('dr-list'), drEmpty: $('dr-empty'),
    mkOnDot: $('mk-on-dot'), mkBtn: $('mk-btn'), mkDlg: $('mk-dlg'), mkTitle: $('mk-title'), mkState: $('mk-state'),
    mkOn: $('mk-on'), mkOnL: $('mk-on-l'), mkOnWrap: $('mk-on-wrap'), mkMore: $('mk-more'), mkX: $('mk-x'),
    mkNewBtn: $('mk-new'), mkNewL: $('mk-new-l'), mkList: $('mk-list'), mkEd: $('mk-ed'), mkOrder: $('mk-order'), mkNote: $('mk-note'),
  };

  // Texts that sit in the page itself; again on every change of language.
  function staticTexts() {
    document.documentElement.lang = LANG;
    for (const e of document.querySelectorAll('[data-t]')) e.textContent = t(e.dataset.t);
    for (const e of document.querySelectorAll('[data-t-ph]')) e.placeholder = t(e.dataset.tPh);
    for (const e of document.querySelectorAll('[data-t-label]')) e.setAttribute('aria-label', t(e.dataset.tLabel));
    for (const [el, key] of [[els.dtabAdd, 'newRequest'], [els.logoutBtn, 'logout'], [els.coNew, 'coNew']]) {
      el.title = t(key);
      el.setAttribute('aria-label', t(key));
    }
    els.splitter.title = $('w-splitter').title = t('treeResize');
    const ls = els.langLogin;
    ls.replaceChildren(...langChoices().map(([v, label]) => new Option(label, v)));
    ls.value = langPref;
  }
  staticTexts();

  // ---------- Preferences ----------

  const pref = {
    get(k, d) { try { const v = localStorage.getItem('hs.' + k); return v == null ? d : v; } catch { return d; } },
    set(k, v) { try { localStorage.setItem('hs.' + k, String(v)); } catch { /* storage may be off */ } },
  };

  // 'phone' is the look of the app on the phone, which the server put on the page; 'auto' the browser's.
  const THEMES = ['phone', 'auto', 'light', 'dark', 'warm', 'dracula'], LOOKS = ['light', 'dark', 'warm', 'dracula'];
  let theme = THEMES.includes(pref.get('theme')) ? pref.get('theme') : 'phone';
  let phoneLook = document.documentElement.dataset.phone;
  function applyTheme() {
    const look = theme === 'phone' ? phoneLook : theme;
    if (LOOKS.includes(look)) document.documentElement.dataset.theme = look;
    else delete document.documentElement.dataset.theme;
    for (const m of THEMES) $('ico-' + m).toggleAttribute('hidden', m !== theme);
    els.themeBtn.title = `${t('appearance')}\n${t('theme_' + theme)}`;
    els.themeBtn.setAttribute('aria-label', t('appearance'));
  }
  // One button for how the page looks: the theme and the language.
  els.themeBtn.addEventListener('click', (e) => {
    e.stopPropagation();
    if (pop.anchor === els.themeBtn) { closePop(); return; }
    const r = els.themeBtn.getBoundingClientRect();
    const radio = (label, on, fn) => ({ radio: true, label, checked: on, onClick: fn });
    openPop([
      { head: t('themeHead') },
      radio(t('themePhone'), theme === 'phone', () => setTheme('phone')),
      radio(t('themeAuto'), theme === 'auto', () => setTheme('auto')),
      radio(t('themeLight'), theme === 'light', () => setTheme('light')),
      radio(t('themeDark'), theme === 'dark', () => setTheme('dark')),
      radio(t('themeWarm'), theme === 'warm', () => setTheme('warm')),
      radio(t('themeDracula'), theme === 'dracula', () => setTheme('dracula')),
      { sep: true },
      { head: t('langHead') },
      ...langChoices().map(([v, label]) => radio(label, langPref === v, () => setLang(v))),
    ], r.right - 200, r.bottom + 4, els.themeBtn);
  });
  function setTheme(v) {
    theme = v;
    pref.set('theme', theme);
    applyTheme();
  }
  applyTheme();
  els.langLogin.addEventListener('change', () => setLang(els.langLogin.value));

  // ---------- API ----------

  class HttpError extends Error {
    constructor(status) { super('HTTP ' + status); this.status = status; }
  }
  // The session is a cookie plus this token: the browser also sends the cookie to other servers on
  // the same host (any port), the token only goes from this tab.
  let sessionToken = '';
  try { sessionToken = sessionStorage.getItem('hs.token') || ''; } catch { /* storage may be off */ }
  const authHeaders = (more) => Object.assign({ 'X-HS-Token': sessionToken }, more || {});
  function dropToken() { sessionToken = ''; try { sessionStorage.removeItem('hs.token'); } catch { /* storage may be off */ } }
  // Bumped whenever the session ends: work started before that drops its result.
  let authGen = 0;
  async function api(path, opts) {
    const o = Object.assign({ credentials: 'same-origin', cache: 'no-store' }, opts);
    o.headers = authHeaders(o.headers);
    const gen = authGen;
    const res = await fetch(path, o);
    if (res.status === 401) { if (gen === authGen) showLogin(); throw new HttpError(401); }
    if (!res.ok) throw new HttpError(res.status);
    return res;
  }
  const apiJson = async (p, o) => (await api(p, o)).json();
  const validId = (id) => Number.isSafeInteger(id) && id >= 0;
  // The copy of a request kept with a saved finding has one below zero: no list of the traffic has it.
  const copies = new Map();
  const flowOf = (id) => (id < 0 ? copies : st.byId).get(id);
  const is401 = (e) => e instanceof HttpError && e.status === 401;

  // ---------- State ----------

  const st = {
    authed: false,
    byId: new Map(),
    ids: [],            // all flow ids, ascending
    items: [],          // the visible list: flows and group headers, newest first
    shown: 0,
    epoch: null,
    seq: 0,
    caStore: 'unknown', // where the phone trusts the CA: none, user, system (/api/status)
    capturing: null,
    version: '',
    conn: 'connecting',
    mocksActive: false, // mock rules change live traffic (/api/status)
    cursor: null,       // keyboard selection
    openId: null,       // flow shown in the detail pane
    newAbove: 0,
    sel: new Set(),     // rows picked with Ctrl/Cmd or Shift
  };
  // The levels of the core (RiskLevel): what the page calls each and the tone of its badge.
  const RISKS = { __proto__: null, High: { k: 'high', name: 'riskHigh', many: 'findingsHigh', tone: 't-bad' }, Medium: { k: 'medium', name: 'riskMedium', many: 'findingsMedium', tone: 't-warn' },
    Low: { k: 'low', name: 'riskLow', many: 'findingsLow', tone: 't-neu' } };
  // app, host and ep narrow the list to a node of the app tree (ep is "METHOD /path").
  const SENT_KEY = '\u0001sent';
  const filter = { terms: [], methods: new Set(), statuses: new Set(), tags: new Set(), types: new Set(), app: null, host: null, ep: null, decrypted: false, risky: false };

  function prep(f) {
    const a = f.app && typeof f.app === 'object' ? f.app : null;
    f.app = a;
    f.method = typeof f.method === 'string' ? f.method : '';
    f.host = f.host == null ? '' : String(f.host);
    f.path = f.path == null ? '' : String(f.path);
    f._http = f.method !== '';
    f.mock = mkMark(f.mock);
    f._sc = statusClass(f);
    f._kind = kindOf(f);
    // A request sent from here (replay, editor) that the phone could not tie to an app goes in
    // its own group, not among the unknown apps.
    const ours = !a && f.tag === 'replay';
    f._appKey = a ? (a.package ? String(a.package) : 'uid:' + a.uid) : ours ? SENT_KEY : '';
    f._appName = a ? String(a.label || a.package || 'uid ' + a.uid) : ours ? t('sentApp') : '';
    f._hostKey = f.host + portSuffix(f);
    f._ep = f._http ? f.method.toUpperCase() + ' ' + (f.path.split('?')[0] || '/') : '~' + String(f.protocol || '');
    f._tk = f._appKey + '\u0000' + f._hostKey + '\u0000' + f._ep;
    f._fk = f.id + ':' + f.startedMs;
    f._t = fmtTime(f.startedMs);
    f._hay = [f.method, f.protocol, f._hostKey, f.path, f.status == null ? '' : f.status, f._sc,
      f._appName, a && a.package ? a.package : '', f.state === 'error' ? 'error ' + (f.error || '') : '', f.tag || '',
      // The address in one piece, as "Copy URL" gives it, and the path as a person writes it.
      f._http ? `${f.scheme || ''}://${f._hostKey}${f.path}` : '', f.path.includes('%') ? dec(f.path) : '']
      .join(' ').toLowerCase();
    return f;
  }
  // Ids are unique only within one run of the app on the phone: with the start time they name a
  // flow for good (drafts, replays in flight).
  const flowKey = (id) => { const f = flowOf(id); return f ? f._fk : id + ':'; };
  function idPos(id) {
    const ids = st.ids;
    let lo = 0, hi = ids.length;
    while (lo < hi) { const mid = (lo + hi) >> 1; if (ids[mid] < id) lo = mid + 1; else hi = mid; }
    return lo;
  }
  function ingest(f) {
    if (!f || !validId(f.id)) return;
    prep(f);
    const old = flowOf(f.id);
    if (!old) {
      const ids = st.ids;
      if (!ids.length || f.id > ids[ids.length - 1]) ids.push(f.id);
      else ids.splice(idPos(f.id), 0, f.id);
      treeCount(f, 1);
    } else if (old._tk !== f._tk) {
      treeCount(old, -1);
      treeCount(f, 1);
    }
    st.byId.set(f.id, f);
  }
  function removeFlow(id) {
    const f = flowOf(id);
    if (!f) return false;
    st.byId.delete(id);
    const i = idPos(id);
    if (st.ids[i] === id) st.ids.splice(i, 1);
    treeCount(f, -1);
    return true;
  }
  function replaceAll(list) {
    st.byId.clear();
    st.ids = [];
    bodyCache.clear();
    treeReset();
    for (const f of list || []) ingest(f);
  }

  function matches(f) {
    if (filter.decrypted && !f._http) return false;
    if (filter.risky && !RISKS[f.risk]) return false;
    if (filter.methods.size && !filter.methods.has(f.method.toUpperCase())) return false;
    if (filter.statuses.size && !filter.statuses.has(f._sc)) return false;
    if (filter.types.size && !filter.types.has(f._kind)) return false;
    if (filter.tags.size && !filter.tags.has(f.tag) && !(f.mock && filter.tags.has('mock'))) return false;
    if (filter.app !== null && f._appKey !== filter.app) return false;
    if (filter.host !== null && f._hostKey !== filter.host) return false;
    if (filter.ep !== null && f._ep !== filter.ep) return false;
    for (const term of filter.terms) if (!f._hay.includes(term)) return false;
    return true;
  }
  function rebuild() {
    const pinned = [], rest = [];
    for (let i = st.ids.length - 1; i >= 0; i--) {
      const f = flowOf(st.ids[i]);
      if (f && matches(f)) (f.pinned ? pinned : rest).push(f);
    }
    st.shown = pinned.length + rest.length;
    st.items = pinned.length
      ? [{ g: t('pinned'), n: pinned.length }, ...pinned, { g: t('allRequests'), n: rest.length }, ...rest]
      : rest;
  }
  function indexOfId(id) {
    const items = st.items;
    for (let i = 0; i < items.length; i++) if (items[i].id === id) return i;
    return -1;
  }
  const filtering = () => filter.terms.length || filter.methods.size || filter.statuses.size || filter.tags.size || filter.types.size ||
    filter.app !== null || filter.host !== null || filter.ep !== null || filter.decrypted || filter.risky;

  // ---------- Virtual list ----------
  //
  // Two lines a row: the method, the path and the status, then the host and how long it took.

  const ROW_H = 48;
  const pool = [];
  let rafPending = false;

  function makeRow() {
    const r = h('div', 'row');
    const c = { m: h('span', 'badge'), path: h('span', 'c-path'), st: h('span', 'badge'), sub: h('span', 'c-sub'), host: h('span', 'c-host'),
      tag: h('span', 'tag'), mk: h('span', 'tag mk'), dur: h('span', 'c-dur'), rk: h('span', 'c-rk') };
    c.rk.append(icon('bug'));
    c.sub.append(c.rk, c.host, c.mk, c.tag);
    r._g = h('span', 'glabel');
    r.append(c.m, c.path, c.st, c.sub, c.dur, r._g);
    r._c = c;
    return r;
  }
  function fillRow(r, it, i) {
    r._i = i;
    if (it.g != null) {
      if (r._it !== it) { r._it = it; r.title = ''; r.className = 'row grp'; r._g.textContent = `${it.g} · ${num(it.n)}`; }
      return;
    }
    const cur = it.id === st.cursor, open = it.id === st.openId, sel = st.sel.has(it.id);
    if (r._it === it && r._cur === cur && r._open === open && r._sel === sel) return;
    r._it = it; r._cur = cur; r._open = open; r._sel = sel;
    r.className = 'row' + (cur ? ' cur' : '') + (open ? ' open' : '') + (sel ? ' msel' : '') + (it.state === 'error' ? ' is-err' : '') + (it.hold ? ' held' : '');
    const c = r._c;
    const m = it._http ? it.method.toUpperCase() : PROTO_SHORT[it.protocol] || '?';
    c.m.textContent = vis(m).slice(0, 12);
    c.m.className = 'badge ' + (it._http ? methodCls(m) : 'proto') + (m.length > 5 ? ' long' : '');
    const named = it._http || !!it.path;
    c.path.className = 'c-path' + (named ? '' : ' nd');
    c.path.textContent = named ? vis(it.path) : ndLabel(it.protocol);
    c.host.textContent = vis(it.host) + portSuffix(it);
    c.tag.hidden = !it.tag;
    c.tag.textContent = it.tag ? (it.tag === 'replay' ? t('sentChip') : vis(it.tag).slice(0, 16)) : '';
    c.mk.hidden = !it.mock;
    c.mk.textContent = it.mock ? mkTagText(it.mock) : '';
    c.st.textContent = it.hold ? t('stHeld') : statusText(it);
    c.st.className = 'badge ' + (it.hold ? 't-held' : TONE[it._sc]);
    c.dur.textContent = fmtDur(it.durationMs);
    // A finding to look at; a low one only where the user turned its rule on, and the list says so.
    const risk = RISKS[it.risk];
    c.rk.hidden = !risk;
    c.rk.className = 'c-rk' + (risk ? ' r-' + risk.k : '');
    const ik = it.state === 'error' ? 'err' : it._kind;
    r.title = [`${vis(m)} ${vis(it._hostKey)}${named ? vis(it.path) : ''}`.slice(0, 600), it.state === 'error' && it.error ? errText(it.error) : '',
      [it._t, vis(it._appName), ik && ik !== 'err' ? kindName(ik) : ''].filter(Boolean).join(' · '),
      `↑ ${fmtSize(it.requestSize)}  ↓ ${fmtSize(it.responseSize)}`, it.mock ? mkTagTitle(it.mock) : '',
      risk ? `${t('findings')}: ${t(risk.name)}` : ''].filter(Boolean).join('\n');
  }
  function renderRows() {
    rafPending = false;
    const sc = els.scroller, items = st.items;
    const first = Math.max(0, Math.floor(sc.scrollTop / ROW_H) - 4);
    const last = Math.min(items.length, first + Math.ceil(sc.clientHeight / ROW_H) + 10);
    els.win.style.transform = `translateY(${first * ROW_H}px)`;
    while (pool.length < last - first) { const r = makeRow(); pool.push(r); els.win.append(r); }
    for (let k = 0; k < pool.length; k++) {
      const r = pool[k], i = first + k;
      if (i < last) { r.hidden = false; fillRow(r, items[i], i); } else if (!r.hidden) { r.hidden = true; r._it = null; }
    }
    if (st.newAbove && sc.scrollTop < ROW_H) setNewAbove(0);
  }
  function scheduleRows() {
    if (!rafPending) { rafPending = true; requestAnimationFrame(renderRows); }
  }
  function setNewAbove(n) {
    st.newAbove = n;
    els.newAbove.hidden = n <= 0;
    if (n > 0) els.newAbove.textContent = t('newAbove', { n: num(n) });
  }

  // Rebuilds the visible list, keeping the row at the top of the viewport in place when the
  // user has scrolled away from the newest requests.
  function refreshList() {
    const sc = els.scroller;
    let anchorId = null, anchorIdx = 0, anchorOff = 0;
    if (sc.scrollTop >= ROW_H) {
      anchorIdx = Math.floor(sc.scrollTop / ROW_H);
      // A group header at the top ("All requests") is not a flow: the row under it is the anchor.
      if (st.items[anchorIdx] && st.items[anchorIdx].g != null) anchorIdx++;
      const it = st.items[anchorIdx];
      if (it && it.id != null) { anchorId = it.id; anchorOff = sc.scrollTop - anchorIdx * ROW_H; }
    }
    rebuild();
    els.spacer.style.height = st.items.length * ROW_H + 'px';
    if (anchorId != null) {
      const j = indexOfId(anchorId);
      if (j >= 0) {
        sc.scrollTop = j * ROW_H + anchorOff;
        if (j > anchorIdx) setNewAbove(st.newAbove + j - anchorIdx);
      }
    } else if (sc.scrollTop < ROW_H) setNewAbove(0);
    for (const r of pool) r._it = null;
    renderRows();
    updateCounts();
  }
  function ensureVisible(i) {
    const sc = els.scroller, top = i * ROW_H;
    if (top < sc.scrollTop) sc.scrollTop = top;
    else if (top + ROW_H > sc.scrollTop + sc.clientHeight) sc.scrollTop = top + ROW_H - sc.clientHeight;
  }
  function moveCursor(d) {
    const items = st.items;
    if (!items.length) return;
    let i = st.cursor == null ? -1 : indexOfId(st.cursor);
    if (i < 0) i = d > 0 ? -1 : items.length;
    do { i += d; } while (i >= 0 && i < items.length && items[i].g != null);
    if (i < 0 || i >= items.length) return;
    st.cursor = items[i].id;
    ensureVisible(i);
    renderRows();
  }

  els.scroller.addEventListener('scroll', scheduleRows, { passive: true });
  new ResizeObserver(scheduleRows).observe(els.scroller);

  els.scroller.addEventListener('click', (e) => {
    const r = e.target.closest('.row');
    if (!r || r._i == null) return;
    const it = st.items[r._i];
    if (!it || it.id == null) return;
    if (e.metaKey || e.ctrlKey) {
      // Ctrl/Cmd+click: add or drop the row (the open one counts as picked when the pick starts).
      if (!st.sel.size && st.openId != null && st.openId !== it.id && st.byId.has(st.openId)) st.sel.add(st.openId);
      if (st.sel.has(it.id)) st.sel.delete(it.id); else st.sel.add(it.id);
      st.cursor = it.id;
    } else if (e.shiftKey && st.cursor != null) {
      const a = indexOfId(st.cursor), b = r._i;
      if (a >= 0) {
        st.sel.clear();
        for (let i = Math.min(a, b); i <= Math.max(a, b); i++) if (st.items[i].id != null) st.sel.add(st.items[i].id);
      }
    } else {
      if (st.sel.size) st.sel.clear();
      for (const x of pool) x._it = null;
      openDetail(it.id);
      updateCounts();
      return;
    }
    for (const x of pool) x._it = null;
    renderRows();
    updateCounts();
  });
  els.scroller.addEventListener('dblclick', (e) => { if (e.target.closest('.row')) pinTab(activeDraft()); });
  // Shift+click picks a range: keep the browser from selecting the text of the rows meanwhile.
  els.scroller.addEventListener('mousedown', (e) => { if (e.shiftKey && e.target.closest('.row')) e.preventDefault(); });
  els.newAbove.addEventListener('click', () => { els.scroller.scrollTop = 0; setNewAbove(0); });

  function updateCounts() {
    const total = st.byId.size;
    els.count.textContent = (filtering() ? t('shownOf', { a: num(st.shown), b: num(total) }) : num(total)) +
      (st.sel.size ? ' · ' + t('selectedN', { n: num(st.sel.size) }) : '');
    const empty = st.items.length === 0;
    els.listEmpty.hidden = !empty;
    if (empty) {
      const none = total === 0;
      els.listEmptyT.textContent = none ? t('waiting') : t('noMatch');
      els.listEmptyS.textContent = none ? t('waitingHint') : t('noMatchHint', { n: num(total) });
      els.listEmptyBtn.hidden = none;
    }
    renderConn();
    paintScope();
    updateClearBtn();
  }

  // ---------- Filters ----------

  function onFilterChange() {
    els.scroller.scrollTop = 0;
    setNewAbove(0);
    paintFilters();
    refreshList();
    treePaint();
  }
  let qTimer = 0;
  els.q.addEventListener('input', () => {
    clearTimeout(qTimer);
    qTimer = setTimeout(() => {
      filter.terms = els.q.value.toLowerCase().split(/\s+/).filter(Boolean);
      onFilterChange();
    }, 120);
  });
  // Kinds, methods and statuses: a button each, with a menu of checkboxes; the button names what
  // is picked.
  const TYPES = [['json', 'JSON'], ['html', 'HTML'], ['xml', 'XML'], ['text'], ['js', 'JS'], ['css', 'CSS'], ['image'], ['media'], ['binary'], ['ws', 'WebSocket']]
    .map(([k, name]) => ({ k, name: () => name || t('ft_' + k) }));
  const STATUSES = ['2xx', '3xx', '4xx', '5xx', 'err'].map((k) => ({ k, name: () => (k === 'err' ? t('errors') : k) }));
  const TAGS = [{ k: 'replay', name: () => t('sentChip') }, { k: 'mock', name: () => t('mkChip') }];
  // The usual methods, then any other the traffic has.
  const FILTER_METHODS = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD', 'OPTIONS'];
  function filterMethods() {
    const more = new Set(filter.methods);
    for (const f of st.byId.values()) if (f.method) more.add(f.method.toUpperCase());
    for (const m of FILTER_METHODS) more.delete(m);
    return [...FILTER_METHODS, ...[...more].sort()].map((k) => ({ k, name: () => vis(k) }));
  }
  function paintFilters() {
    const paint = (b, key, names) => {
      b.firstElementChild.textContent = !names.length ? t(key) : names.length === 1 ? `${t(key)}: ${names[0]}` : `${t(key)}: ${num(names.length)}`;
      b.setAttribute('aria-pressed', String(names.length > 0));
      b.title = names.length > 1 ? names.join(', ') : '';
    };
    const picked = (list, set) => list.filter((x) => set.has(x.k)).map((x) => x.name());
    paint(els.typeBtn, 'colType', picked(TYPES, filter.types));
    paint(els.methodBtn, 'colMethod', picked(filterMethods(), filter.methods));
    paint(els.statusBtn, 'colStatus', [...picked(STATUSES, filter.statuses), ...picked(TAGS, filter.tags), ...(filter.decrypted ? [t('onlyDecrypted')] : []), ...(filter.risky ? [t('findings')] : [])]);
    els.resetFilters.setAttribute('aria-pressed', String(!filtering()));
    els.resetFilters.title = filtering() ? t('resetFilters') : '';
    paintScope();
  }
  // The app, host or endpoint picked in the tree; a click lets it go.
  function paintScope() {
    els.scope.hidden = filter.app === null;
    const n = filter.app === null ? null : treeFind([filter.app, filter.host, filter.ep].filter((x) => x !== null));
    els.scopeT.textContent = n ? vis(nodeWhat(n)) : vis([filter.host, filter.ep].filter(Boolean).join(' · ')) || t('app');
    els.scope.title = `${els.scopeT.textContent}\n${t('treeUnfilter')}`;
  }
  function filterMenu(b, items) {
    const r = b.getBoundingClientRect();
    openPop(items().map((x) => (x.sep ? x : {
      check: true, label: x.name, checked: x.on,
      onChange: (on) => { x.set(on); onFilterChange(); filterMenu(b, items); },
    })), r.left, r.bottom + 4, b);
  }
  const inSet = (set) => (x) => ({ name: x.name(), on: set.has(x.k), set: (on) => { if (on) set.add(x.k); else set.delete(x.k); } });
  for (const [b, items] of [
    [els.typeBtn, () => TYPES.map(inSet(filter.types))],
    [els.methodBtn, () => filterMethods().map(inSet(filter.methods))],
    [els.statusBtn, () => [...STATUSES.map(inSet(filter.statuses)), { sep: true }, ...TAGS.map(inSet(filter.tags)), { sep: true },
      { name: t('onlyDecrypted'), on: filter.decrypted, set: (on) => { filter.decrypted = on; } },
      { name: t('findings'), on: filter.risky, set: (on) => { filter.risky = on; } }]],
  ]) {
    b.addEventListener('click', (e) => {
      e.stopPropagation();
      if (pop.anchor === b) { closePop(); return; }
      filterMenu(b, items);
    });
  }
  function resetFilters() {
    els.q.value = '';
    filter.terms = [];
    filter.methods.clear();
    filter.statuses.clear();
    filter.tags.clear();
    filter.types.clear();
    filter.app = filter.host = filter.ep = null;
    filter.decrypted = filter.risky = false;
    onFilterChange();
  }
  els.resetFilters.addEventListener('click', resetFilters);
  els.listEmptyBtn.addEventListener('click', resetFilters);
  els.scope.addEventListener('click', () => { filter.app = filter.host = filter.ep = null; onFilterChange(); els.scroller.focus(); });

  // ---------- Connection and polling ----------

  function renderConn() {
    const c = st.conn;
    let cls = 'conn', text;
    if (c === 'offline') { cls += ' offline'; text = t('noConn'); }
    else if (c === 'connecting') text = t('connecting');
    else if (c === 'paused') text = t('paused');
    else { cls += st.capturing === false ? ' live stopped' : ' live'; text = st.capturing === false ? t('stopped') : t('capturing'); }
    els.conn.className = cls;
    els.connText.textContent = text;
    els.connCount.textContent = '· ' + requestsN(st.byId.size);
    els.conn.title = (c === 'live' ? t('liveTitle') : text) + (st.version ? `\nHttpSapsan ${st.version}` : '');
  }
  function setConn(c) { if (st.conn !== c) { st.conn = c; renderConn(); } }

  let pollTimer = 0, polling = false, fails = 0, ticks = 0;
  async function refreshStatus() {
    const s = await apiJson('/api/status');
    const capturing = !!s.capturing;
    const version = typeof s.version === 'string' ? s.version : '';
    st.caStore = typeof s.caStore === 'string' ? s.caStore : 'unknown';
    if (LOOKS.includes(s.look) && s.look !== phoneLook) { phoneLook = s.look; applyTheme(); }
    coStatus(s.collectionsRevision);
    fiStatus(s.security);
    spStatus(s.steps);
    mkStatus(!!s.mocksActive, Number.isSafeInteger(s.mocksRevision) ? s.mocksRevision : null);
    if (capturing !== st.capturing || version !== st.version) {
      st.capturing = capturing;
      st.version = version;
      renderConn();
    }
  }
  async function loadAll(gen) {
    const d = await apiJson('/api/flows');
    if (gen !== authGen) return false;
    replaceAll(d.flows);
    st.epoch = d.epoch;
    st.seq = d.seq;
    return true;
  }
  function schedule(ms) {
    clearTimeout(pollTimer);
    pollTimer = setTimeout(tick, ms);
  }
  // Drafts saved in this tab come back only once the session is known to be alive: a session the
  // phone ended (401) takes them with it.
  let draftsRestored = false;
  async function tick() {
    if (!st.authed || polling) return;
    if (document.visibilityState !== 'visible') { setConn('paused'); return; }
    polling = true;
    const gen = authGen;
    try {
      let changed = null, removed = null, reset = false;
      if (st.epoch == null) { if (!(await loadAll(gen))) return; reset = true; }
      else {
        const d = await apiJson(`/api/changes?since=${encodeURIComponent(st.seq)}&epoch=${encodeURIComponent(st.epoch)}`);
        if (gen !== authGen) return;
        if (d.reset) { replaceAll(d.flows); st.epoch = d.epoch; st.seq = d.seq; reset = true; }
        else if (d.epoch !== st.epoch) { if (!(await loadAll(gen))) return; reset = true; }
        else {
          if (Array.isArray(d.flows) && d.flows.length) { changed = new Set(); for (const f of d.flows) { ingest(f); changed.add(f.id); } }
          if (Array.isArray(d.removed) && d.removed.length) {
            removed = new Set();
            for (const id of d.removed) if (removeFlow(id)) removed.add(id);
            if (!removed.size) removed = null;
          }
          st.seq = d.seq;
        }
        coStatus(d.collectionsRevision);
        fiStatus(d.security);
        spStatus(d.steps);
      }
      if (ticks++ % 6 === 0) await refreshStatus();
      if (gen !== authGen) return;
      fails = 0;
      els.shell.hidden = false;
      setConn('live');
      if (!draftsRestored) {
        // The copies of the saved findings come with the findings: without them their tabs would go,
        // so they are asked for again in the next round.
        const wait = !fi.loaded && [].concat((session.get() || {}).drafts || []).some((o) => o && (o.flowId < 0 || o.from < 0));
        if (wait) await fiLoad();
        if (gen !== authGen) return;
        if (!wait || fi.loaded) {
          restoreDrafts();
          draftsRestored = true;
          saveSoon();
        }
        if (draftsRestored || !cmp.drafts.length) renderWork();
      }
      if (reset || changed || removed) onFlowsChanged(reset, changed, removed);
      icLoop();
      schedule(700);
    } catch (e) {
      if (gen !== authGen || is401(e)) return;
      fails++;
      els.shell.hidden = false;
      setConn('offline');
      schedule(Math.min(10000, 700 * 2 ** Math.min(fails, 4)));
    } finally {
      polling = false;
      // The session ended and a new one started while this tick was out: poll for the new one.
      if (gen !== authGen && st.authed) schedule(0);
    }
  }
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible' && st.authed) schedule(0);
  });

  function flowGone(d) {
    const f = flowOf(d.flowId);
    return !f || (!!d.flowFk && f._fk !== d.flowFk);
  }
  function onFlowsChanged(reset, changed, removed) {
    refreshList();
    treeSync();
    // Flows that went: deleted, or the app started again on the phone and the same id names another.
    const gone = new Set();
    if (reset || removed) {
      for (const d of cmp.drafts) {
        if (d.flowId == null) continue;
        if (flowGone(d)) gone.add(d.flowId);
      }
    }
    if (gone.size) flowsGone(gone);
    if (det.id != null && (reset || (changed && changed.has(det.id)))) {
      const f = flowOf(det.id);
      if (f) {
        liveUpdate(f);
        if (sigOf(f) !== det.sig) refreshDetail();
      }
    }
    tryReveal();
    // Its requests may have come later than the finding, or gone.
    if (info && (info.finds || info.step != null)) renderInfoPane();
    renderSteps();
  }

  // ---------- Login ----------

  // Everything this tab holds of the captured traffic and of the drafts goes, at once: on log
  // out and when the phone ends the session (401). Work still in flight sees authGen change and
  // drops its result.
  function wipeSession() {
    authGen++;
    st.authed = false;
    clearTimeout(pollTimer);
    dropToken();
    closePop();
    if (els.pmDlg.open) els.pmDlg.close();
    if (els.cfDlg.open) els.cfDlg.close();
    coReset();
    setMenu(false);
    hideToast();
    replaying.clear();
    st.sel.clear();
    closeDetail();
    replaceAll([]);
    st.epoch = null;
    st.seq = 0;
    st.cursor = null;
    st.openId = null;
    for (const k of Object.keys(bodyState)) delete bodyState[k];
    bodyCache.clear();
    // The pooled rows keep the text of the flows they showed last.
    els.win.replaceChildren();
    pool.length = 0;
    tree.pool.length = 0;
    els.tWin.replaceChildren();
    els.treeQ.value = '';
    tree.q = '';
    forgetOpenNodes();
    icReset();
    mkReset();
    fiReset();
    spReset();
    ruReset();
    clearDrafts();
    draftsRestored = true;
    resetFilters();
    setPart('list');
    setView('traffic');
  }
  let started = false; // this page was signed in once already
  let loginSaid = null; // the text under the code, made again when the language changes
  function loginSay(text) { loginSaid = text; els.loginErr.textContent = text ? text() : ''; }
  function showLogin(asked) {
    if (!els.login.hidden) return;
    // The phone ended a session this tab had: say so, or the code asked for again looks like a fault.
    const ended = !asked && !!sessionToken;
    wipeSession();
    els.shell.hidden = true;
    els.login.hidden = false;
    loginSay(ended ? () => t('sessionEnded') : null);
    els.code.value = '';
    els.code.focus();
  }
  let loginBusy = false;
  async function submitCode() {
    // Typing the 6th digit already sends the code: an Enter right after must not log in a second
    // time, or the first login's page (its token) no longer matches the new cookie and is sent back
    // to the login with a 401.
    if (loginBusy || els.login.hidden) return;
    const code = els.code.value.replace(/\D/g, '');
    if (code.length !== 6) { loginSay(() => t('codeLen')); return; }
    loginBusy = true;
    els.loginBtn.disabled = true;
    loginSay(null);
    try {
      const res = await fetch('/api/login', {
        method: 'POST', credentials: 'same-origin', cache: 'no-store',
        headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code }),
      });
      if (res.ok) {
        let j = {};
        try { j = await res.json(); } catch { /* no body */ }
        sessionToken = typeof j.token === 'string' ? j.token : '';
        sessionStorage.setItem('hs.token', sessionToken);
        // The phone was restarted, maybe with a newer app: the page it serves now, not the one
        // this tab has had since before.
        if (started) { location.reload(); return; }
        els.login.hidden = true;
        start();
        return;
      }
      if (res.status === 429) loginSay(() => t('tooMany'));
      else if (res.status === 401) {
        let j = {};
        try { j = await res.json(); } catch { /* no body */ }
        if (j && j.rotated) loginSay(() => t('rotated'));
        else if (j && Number.isInteger(j.attemptsLeft)) loginSay(() => t('wrongCode', { n: j.attemptsLeft }));
        else loginSay(() => t('wrongCodeNoN'));
      } else loginSay(() => t('loginFailed', { n: res.status }));
      els.code.select();
    } catch {
      loginSay(() => t('noConn'));
    } finally {
      loginBusy = false;
      els.loginBtn.disabled = false;
    }
  }
  els.code.addEventListener('input', () => {
    const v = els.code.value.replace(/\D/g, '').slice(0, 6);
    if (v !== els.code.value) els.code.value = v;
    if (v.length === 6) submitCode();
  });
  els.code.addEventListener('keydown', (e) => { if (e.key === 'Enter') submitCode(); });
  els.loginBtn.addEventListener('click', submitCode);

  // The page is cleared first; the phone hears about it when it can (keepalive survives a closed
  // tab), and nothing waits for it.
  els.logoutBtn.addEventListener('click', () => {
    const headers = authHeaders();
    showLogin(true);
    fetch('/api/logout', { method: 'POST', credentials: 'same-origin', cache: 'no-store', keepalive: true, headers }).catch(() => {});
  });

  function start() {
    started = true;
    st.authed = true;
    els.login.hidden = true;
    st.conn = 'connecting';
    st.epoch = null;
    renderConn();
    schedule(0);
  }

  // ---------- Export: HAR and Postman ----------

  // Long id lists go in parts so the URL stays short; the parts are merged here.
  const ID_CHUNK = 400;
  const idChunks = (ids) => { const out = []; for (let i = 0; i < ids.length; i += ID_CHUNK) out.push(ids.slice(i, i + ID_CHUNK)); return out; };
  async function fetchHar(ids) {
    if (!ids) return (await api('/api/har')).blob();
    const chunks = idChunks(ids);
    if (chunks.length === 1) return (await api('/api/har?ids=' + chunks[0].join(','))).blob();
    let har = null;
    for (const c of chunks) {
      const j = await apiJson('/api/har?ids=' + c.join(','));
      if (!har) har = j;
      else if (j && j.log && Array.isArray(j.log.entries)) for (const e of j.log.entries) har.log.entries.push(e);
    }
    return new Blob([JSON.stringify(har)]);
  }
  async function exportHar(ids, name) {
    const gen = authGen;
    toast(t('harPreparing'));
    try {
      const blob = await fetchHar(ids);
      if (gen !== authGen) return;
      saveBlob(blob, `httpsapsan-${name || stamp()}.har`);
      hideToast();
    } catch (e) {
      if (gen === authGen && !is401(e)) toast(t('harFailed'), true);
    }
  }

  // Postman Collection v2.1: folders per app, then per host (the server builds them). Parts of a
  // long id list are merged folder by folder; with one request per endpoint a later part (newer
  // ids) replaces the same endpoint from an earlier one, as the server does within one part.
  const byName = (a, b) => (a.name < b.name ? -1 : a.name > b.name ? 1 : 0);
  function mergePostman(acc, next, perEndpoint) {
    for (const app of (next && next.item) || []) {
      const a = acc.item.find((x) => x.name === app.name);
      if (!a) { acc.item.push(app); continue; }
      for (const host of app.item || []) {
        const hf = a.item.find((x) => x.name === host.name);
        if (!hf) { a.item.push(host); continue; }
        for (const it of host.item || []) {
          const i = perEndpoint ? hf.item.findIndex((x) => x.name === it.name) : -1;
          if (i >= 0) hf.item[i] = it; else hf.item.push(it);
        }
      }
      a.item.sort(byName);
    }
    acc.item.sort(byName);
  }
  async function fetchPostman(ids, perEndpoint, name) {
    const q = `perEndpoint=${perEndpoint ? 1 : 0}&name=${encodeURIComponent(name)}`;
    if (!ids) return (await api('/api/postman?' + q)).blob();
    const chunks = idChunks(ids);
    if (chunks.length === 1) return (await api(`/api/postman?ids=${chunks[0].join(',')}&${q}`)).blob();
    let col = null;
    for (const c of chunks) {
      const j = await apiJson(`/api/postman?ids=${c.join(',')}&${q}`);
      if (!col) { col = j; if (!Array.isArray(col.item)) col.item = []; } else mergePostman(col, j, perEndpoint);
    }
    return new Blob([JSON.stringify(col)]);
  }
  const FILE_UNSAFE = /[\\/:*?"<>|\u0000-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2066-\u2069]+/g;
  const fileClean = (s) => s.replace(FILE_UNSAFE, '_').replace(/^[\s._]+|[\s._]+$/g, '');
  const fileSafe = (s) => fileClean(s).slice(0, 80);
  // fileSafe for a file's own name: when it is cut to 80 characters, its extension stays.
  const fileNameSafe = (s) => {
    const whole = fileClean(s);
    if (whole.length <= 80) return whole;
    const m = /\.[A-Za-z0-9]{1,8}$/.exec(whole);
    const e = m ? m[0] : '';
    return whole.slice(0, 80 - e.length).replace(/[\s._]+$/, '') + e;
  };
  const pm = { ids: null, texts: null };
  // what: a short description of the requests (text, or a function for one from this page),
  // n: their number, ids: null for all of them.
  function openPostman(ids, n, what, name) {
    closePop();
    setMenu(false);
    pm.ids = ids;
    pm.texts = () => { els.pmWhat.textContent = t('postmanWhat', { what: vis(typeof what === 'function' ? what() : what), n: requestsN(n) }); };
    pm.texts();
    els.pmName.value = vis(name || 'HttpSapsan').slice(0, 120);
    els.pmPer.checked = pref.get('pmPerEndpoint', '1') === '1';
    els.pmDlg.showModal();
    els.pmName.focus();
    els.pmName.select();
  }
  async function runPostman() {
    const ids = pm.ids;
    const name = els.pmName.value.trim() || 'HttpSapsan';
    const per = els.pmPer.checked;
    pref.set('pmPerEndpoint', per ? '1' : '0');
    els.pmDlg.close();
    const gen = authGen;
    toast(t('postmanPreparing'));
    try {
      const blob = await fetchPostman(ids, per, name);
      if (gen !== authGen) return;
      saveBlob(blob, `${fileSafe(name) || 'httpsapsan'}-${stamp()}.postman_collection.json`);
      hideToast();
    } catch (e) {
      if (gen === authGen && !is401(e)) toast(t('postmanFailed'), true);
    }
  }
  els.pmOk.addEventListener('click', runPostman);
  els.pmCancel.addEventListener('click', () => els.pmDlg.close());
  els.pmName.addEventListener('keydown', (e) => { if (e.key === 'Enter') { e.preventDefault(); runPostman(); } });
  els.pmDlg.addEventListener('close', () => { pm.ids = null; pm.texts = null; });

  function saveBlob(blob, name) {
    const url = URL.createObjectURL(new Blob([blob], { type: 'application/octet-stream' }));
    const a = h('a');
    a.href = url;
    a.download = name;
    document.body.append(a);
    a.click();
    a.remove();
    setTimeout(() => URL.revokeObjectURL(url), 30000);
  }
  const shownIds = () => st.items.filter((it) => it.id != null).map((it) => it.id).sort((a, b) => a - b);
  function setMenu(open) {
    els.harMenu.hidden = !open;
    els.harBtn.setAttribute('aria-expanded', String(open));
    if (open) {
      closePop();
      const all = st.byId.size, some = !filtering() || st.shown === 0;
      els.harAll.textContent = t('harAll', { n: num(all) });
      els.harFiltered.textContent = t('harFiltered', { n: num(st.shown) });
      els.pmAll.textContent = t('harAll', { n: num(all) });
      els.pmFiltered.textContent = t('harFiltered', { n: num(st.shown) });
      els.harAll.disabled = els.pmAll.disabled = all === 0;
      els.harFiltered.disabled = els.pmFiltered.disabled = some;
      els.harAll.focus();
    }
  }
  els.harBtn.addEventListener('click', (e) => { e.stopPropagation(); setMenu(els.harMenu.hidden); });
  els.harAll.addEventListener('click', () => { setMenu(false); exportHar(null); });
  els.harFiltered.addEventListener('click', () => { setMenu(false); exportHar(shownIds()); });
  els.pmAll.addEventListener('click', () => openPostman(null, st.byId.size, () => t('postmanAllWhat'), 'HttpSapsan'));
  els.pmFiltered.addEventListener('click', () => {
    const ids = shownIds();
    openPostman(ids, ids.length, () => t('postmanFilteredWhat'), filterName() || 'HttpSapsan');
  });
  // A collection name from the tree selection: the app, the host, or the endpoint.
  function filterName() {
    if (filter.app === null) return '';
    const n = treeFind([filter.app, filter.host, filter.ep].filter((x) => x !== null));
    return n ? n.name : '';
  }
  document.addEventListener('click', (e) => { if (!els.harMenu.hidden && !els.harMenu.contains(e.target)) setMenu(false); });

  // ---------- Popup menu ----------
  //
  // One menu at a time, at a point (context menu) or under a button. Items: {label, onClick,
  // disabled}, {check: true, label, checked, disabled, onChange}, {sep: true}, {head: text}.

  const pop = { anchor: null };
  function openPop(items, x, y, anchor) {
    const el = els.pop;
    const kids = [];
    for (const it of items) {
      if (it.sep) { kids.push(h('div', 'menu-sep')); continue; }
      if (it.head) { kids.push(h('div', 'menu-h', it.head)); continue; }
      if (it.note != null) {
        const n = h('div', 'mnote' + (it.off ? ' off' : ''), it.note);
        if (it.sub) n.append(h('span', 'sub', it.sub));
        kids.push(n);
        continue;
      }
      if (it.check) {
        const l = h('label', 'mi check' + (it.disabled ? ' off' : ''));
        const i = h('input');
        i.type = 'checkbox';
        i.checked = !!it.checked;
        i.disabled = !!it.disabled;
        i.addEventListener('change', () => it.onChange(i.checked));
        l.append(i, h('span', null, it.label));
        if (it.title) l.title = it.title;
        kids.push(l);
        continue;
      }
      const b = h('button', null, null);
      b.type = 'button';
      b.setAttribute('role', it.radio ? 'menuitemradio' : 'menuitem');
      if (it.radio) {
        b.setAttribute('aria-checked', String(!!it.checked));
        const ic = icon('check');
        ic.classList.toggle('off', !it.checked);
        b.append(ic);
      }
      if (it.icon) b.append(icon(it.icon));
      b.append(it.label);
      b.disabled = !!it.disabled;
      if (it.danger) b.className = 'danger';
      b.addEventListener('click', () => { closePop(); it.onClick(); });
      kids.push(b);
    }
    const reopen = pop.anchor === (anchor || null) && !el.hidden;
    el.replaceChildren(...kids);
    el.hidden = false;
    if (pop.anchor && pop.anchor !== anchor) pop.anchor.removeAttribute('aria-expanded');
    pop.anchor = anchor || null;
    if (anchor) anchor.setAttribute('aria-expanded', 'true');
    const r = el.getBoundingClientRect();
    el.style.left = Math.max(8, Math.min(x, window.innerWidth - r.width - 8)) + 'px';
    el.style.top = Math.max(8, Math.min(y, window.innerHeight - r.height - 8)) + 'px';
    if (!reopen) { const f = el.querySelector('button:not(:disabled), input:not(:disabled)'); if (f) f.focus(); }
  }
  function closePop() {
    if (els.pop.hidden) return;
    els.pop.hidden = true;
    els.pop.replaceChildren();
    if (pop.anchor) { pop.anchor.removeAttribute('aria-expanded'); pop.anchor = null; }
  }
  document.addEventListener('mousedown', (e) => { if (!els.pop.hidden && !els.pop.contains(e.target) && e.target !== pop.anchor && !(pop.anchor && pop.anchor.contains(e.target))) closePop(); });
  window.addEventListener('blur', closePop);
  window.addEventListener('resize', closePop);

  // ---------- Clipboard and toast ----------

  let toastTimer = 0;
  function toast(msg, bad) {
    els.toast.textContent = msg;
    els.toast.className = 'toast' + (bad ? ' bad' : '');
    els.toast.hidden = false;
    clearTimeout(toastTimer);
    toastTimer = setTimeout(hideToast, 2400);
  }
  function hideToast() { els.toast.hidden = true; }

  // The Clipboard API may be refused (no permission, an older browser), so fall back to a
  // hidden textarea.
  async function copyText(text, said) {
    let ok = false;
    if (navigator.clipboard && window.isSecureContext) {
      try { await navigator.clipboard.writeText(text); ok = true; } catch { /* fall back */ }
    }
    if (!ok) {
      const ta = h('textarea', 'offscreen');
      ta.value = text;
      ta.setAttribute('readonly', '');
      document.body.append(ta);
      ta.select();
      try { ok = document.execCommand('copy'); } catch { ok = false; }
      ta.remove();
    }
    toast(ok ? said || t('copied') : t('copyFailed'), !ok);
  }
  // A body that is no text goes from a file of its own.
  const copyCommand = (text) => copyText(text, text.includes('--data-binary @body.bin') ? t('curlBodyFile') : '');

  // ---------- The open flow ----------
  //
  // What came back for the request in the open tab: its response, headers, frames and details.
  // gen changes with every flow opened (and on close): replies for an earlier one are dropped.
  // One detail request at a time per flow: a change seen meanwhile only marks it dirty, and the
  // next request goes when the current one is back.

  const det = {
    id: null, key: '', d: null, gone: false, tab: 'body', pref: 'body', sig: '', tabSig: '', gen: 0, done: null,
    ctl: null, dirty: false, lastLoad: 0, wsTimer: 0, view: null, keep: null, ws: null, grow: null,
    meta: h('span', 'w-info'), views: new Set(),
  };
  const blobs = new Set();
  const bodyCache = new Map();
  const bodyState = {};   // per side: { mode, query, cur } kept while the same flow is open
  const replaying = new Set();   // flow keys being sent again

  const sigOf = (f) => [f.state, f.status, f.requestSize, f.responseSize, f.durationMs, f.pinned, f.tag,
    f.hold ? f.hold.hid + ':' + f.hold.deadlineMs : '', f.mock ? [f.mock.req, f.mock.mock, f.mock.resp].join(':') : ''].join('|');
  function revokeBlobs() { for (const u of blobs) URL.revokeObjectURL(u); blobs.clear(); }
  function cancelViews() { for (const v of det.views) v.cancel(); det.views.clear(); }

  function stopDetail() {
    det.gen++;
    if (det.ctl) { det.ctl.abort(); det.ctl = null; }
    clearTimeout(det.wsTimer);
    det.wsTimer = 0;
    det.dirty = false;
    det.view = det.keep = det.ws = det.grow = null;
    cancelViews();
  }
  // Nothing came back yet: a note in place of the response.
  function closeDetail(note) {
    stopDetail();
    det.id = null;
    det.key = det.sig = det.tabSig = '';
    det.d = null;
    det.gone = false;
    st.openId = null;
    revokeBlobs();
    det.meta.replaceChildren();
    els.respSum.replaceChildren();
    els.detBody.replaceChildren(...(note ? [h('div', 'det-msg mid', note)] : []));
    for (const tb of els.tabs) tb.hidden = true;
  }
  function showDetailMessage(msg) {
    stopDetail();
    revokeBlobs();
    det.d = null;
    els.respSum.replaceChildren();
    for (const tb of els.tabs) tb.hidden = true;
    els.detBody.replaceChildren(h('div', 'det-msg mid', msg));
  }

  async function loadDetail(id, refresh) {
    if (!refresh) {
      const same = det.id === id && det.d && !det.gone;
      stopDetail();
      if (det.id !== id) for (const k of Object.keys(bodyState)) delete bodyState[k];
      const f = flowOf(id);
      det.id = id;
      det.key = f ? f._fk : '';
      det.gone = false;
      det.tabSig = '';
      if (!same) {
        det.d = null;
        det.sig = '';
        revokeBlobs();
        det.tab = f && f.protocol === 'WebSocket' ? 'ws' : det.pref;
        if (f) { renderHead(f, null); renderTabs(f, null); } else { els.respSum.replaceChildren(); det.meta.replaceChildren(); }
        els.detBody.replaceChildren(h('div', 'det-msg', t('loading')));
      }
    } else if (det.ctl) { det.dirty = true; return; }
    const gen = det.gen;
    const ctl = det.ctl = new AbortController();
    det.dirty = false;
    try {
      const d = await apiJson('/api/flows/' + encodeURIComponent(id), { signal: ctl.signal });
      if (gen !== det.gen) return;
      if (!d || !d.summary) throw new Error('bad detail');
      prep(d.summary);
      det.d = d;
      det.sig = sigOf(d.summary);
      det.lastLoad = Date.now();
      renderDetail();
    } catch (e) {
      if (gen !== det.gen || (e && e.name === 'AbortError') || is401(e)) return;
      if (e instanceof HttpError && e.status === 404) { showDetailMessage(t('gone')); det.gone = true; }
      else if (!refresh) showDetailMessage(t('loadFailed', { e: e.message }));
    } finally {
      if (det.ctl === ctl) det.ctl = null;
      if (gen === det.gen && det.dirty) {
        det.dirty = false;
        const f = flowOf(id);
        if (f && sigOf(f) !== det.sig) refreshDetail();
      }
    }
  }
  // The open flow changed on the phone.
  function refreshDetail() {
    const id = det.id, f = flowOf(id);
    if (id == null || !f || det.gone) return;
    if (f.protocol === 'WebSocket' && f.state === 'active' && det.d) {
      // A live WebSocket changes with every frame: its frames are fetched only while they are
      // shown, at most every 2.5 s; the head follows the list meanwhile.
      if (det.tab !== 'ws') return;
      const wait = det.lastLoad + 2500 - Date.now();
      if (wait > 0) {
        if (!det.wsTimer) {
          det.wsTimer = setTimeout(() => {
            det.wsTimer = 0;
            const g = flowOf(id);
            if (det.id === id && g && sigOf(g) !== det.sig) refreshDetail();
          }, wait);
        }
        return;
      }
    }
    loadDetail(id, true);
  }
  // The summary in the list is newer than the loaded detail: the head shows it at once.
  function liveUpdate(f) {
    if (!det.key) det.key = f._fk;
    if (!det.d) return;
    renderHead(f, det.d);
    if (det.grow) updateGrow(f);
  }

  function tabsFor(s, d) {
    const list = [];
    if (s.protocol === 'WebSocket' || (d && d.wsMessages && d.wsMessages.length)) list.push('ws');
    if (s._http && s.protocol !== 'WebSocket') list.push('body');
    if (s._http) list.push('headers');
    list.push('details');
    return list;
  }
  function renderTabs(s, d) {
    const avail = tabsFor(s, d);
    if (!avail.includes(det.tab)) det.tab = avail.includes(det.pref) ? det.pref : avail[0];
    for (const tb of els.tabs) {
      const k = tb.dataset.tab;
      tb.hidden = !avail.includes(k);
      tb.setAttribute('aria-selected', String(k === det.tab));
      const n = tb.querySelector('.n');
      if (n) {
        const list = d ? (k === 'ws' ? d.wsMessages : d.responseHeaders) : null;
        n.textContent = Array.isArray(list) && list.length ? num(list.length) : '';
      }
    }
  }
  function renderDetail() {
    const d = det.d;
    const live = flowOf(det.id);
    renderHead(live && live._fk === d.summary._fk ? live : d.summary, d);
    renderTabs(d.summary, d);
    const ts = tabSigOf(d, det.tab);
    if (ts === det.tabSig) return;
    const sameView = !!det.view && det.view.gen === det.gen && det.view.tab === det.tab;
    if (det.tab === 'ws' && sameView && appendWs(d)) { det.tabSig = ts; return; }
    det.tabSig = ts;
    // Rebuilding the same view (the flow changed): scroll, search and focus come back after.
    det.keep = sameView ? keepOf() : null;
    revokeBlobs();
    cancelViews();
    det.ws = det.grow = null;
    const out = [];
    if (det.tab === 'ws') renderWs(d, out);
    else if (det.tab === 'headers') renderRespHeaders(d, out);
    else if (det.tab === 'details') renderInfo(d, out);
    else renderResponse(d, out);
    els.detBody.replaceChildren(...out);
    det.view = { gen: det.gen, tab: det.tab };
    els.detBody.scrollTop = det.keep ? det.keep.scroll : 0;
    // The request's body as it went is drawn by the same viewers: they were cancelled above.
    redrawSent();
  }
  function keepOf() {
    const a = document.activeElement;
    const k = { gen: det.gen, scroll: els.detBody.scrollTop, side: null, s0: 0, s1: 0 };
    if (a && a.dataset && a.dataset.side && els.detBody.contains(a)) { k.side = a.dataset.side; k.s0 = a.selectionStart; k.s1 = a.selectionEnd; }
    return k;
  }
  function restoreKeep(side, q) {
    const k = det.keep;
    if (!k || k.gen !== det.gen || side !== 'response') return;
    det.keep = null;
    els.detBody.scrollTop = k.scroll;
    if (k.side === side && q) {
      q.focus({ preventScroll: true });
      try { q.setSelectionRange(k.s0, k.s1); } catch { /* not a text input */ }
    }
  }
  function tabSigOf(d, tab) {
    const s = d.summary;
    if (tab === 'ws') return `w${s.id}|${(d.wsMessages || []).length}`;
    if (tab === 'details') return `d${s.id}|${sigOf(s)}|${spSig(s.id)}`;
    if (tab === 'headers') return `h${s.id}|${s.status}|${(d.responseHeaders || []).length}`;
    // A response still arriving keeps its view: the body grows behind a "still arriving" flag.
    return `r${s.id}|${s.status}|${s.state}|${s.state === 'active' ? '' : s.responseSize}|${d.responseBodyTruncated}`;
  }
  for (const tb of els.tabs) {
    tb.addEventListener('click', () => {
      const k = tb.dataset.tab;
      if (det.id == null || det.tab === k) return;
      det.tab = k;
      if (k !== 'ws') det.pref = k;
      for (const x of els.tabs) x.setAttribute('aria-selected', String(x.dataset.tab === k));
      // While the detail loads the choice is only kept: it is shown when the detail arrives.
      if (!det.d) return;
      det.tabSig = '';
      renderDetail();
      const f = flowOf(det.id);
      if (f && sigOf(f) !== det.sig) refreshDetail();
    });
  }

  function reasonOf(d, s) {
    s = s || d.summary;
    if (typeof s.status !== 'number') return '';
    return d && d.responseReason && s.status === d.summary.status ? vis(d.responseReason) : REASONS[s.status] || '';
  }
  // The line under the address (the app, the protocol, when, marks), and how it went at the right
  // of the response's tabs. d is null while the detail loads: the list's summary is shown meanwhile.
  function renderHead(s, d) {
    const bits = [];
    if (s.app || s._appName) { const a = h('b', null, vis(s._appName)); if (s.app) a.title = `${vis(s.app.package || '')}\nuid ${s.app.uid}`; bits.push(a); }
    const ver = d && d.httpVersion ? String(d.httpVersion).replace(/^HTTP\/2\.0$/, 'HTTP/2') : s.protocol || '';
    bits.push(h('span', null, [vis(ver), d && d.tlsVersion ? vis(d.tlsVersion) : ''].filter(Boolean).join(' · ')));
    const when = h('span', null, s._t);
    when.title = `${t('started')}: ${fmtDateTime(s.startedMs)}`;
    bits.push(when);
    if (s.pinned) bits.push(h('span', 'pill', t('pinnedYes')));
    if (s.tag && s.tag !== 'replay') bits.push(h('span', 'pill', vis(s.tag)));
    if (s.mock) { const p = h('span', 'pill mk', mkTagText(s.mock)); p.title = mkTagTitle(s.mock); bits.push(p); }
    const step = spLink(s.id);
    if (step) bits.push(step);
    det.meta.replaceChildren(...bits);

    const sum = [];
    const reason = reasonOf(d, s);
    const b = h('span', 'badge ' + TONE[s._sc], s.state === 'error' ? t('st_error') : statusText(s) + (reason ? ' ' + reason : ''));
    const c = s._sc && s._sc !== 'err' && s.state !== 'error' ? text('c' + s._sc) : '';
    if (c) b.title = c;
    sum.push(s.state === 'active' ? h('span', 'badge t-neu', t('st_active')) : b);
    if (s.durationMs != null) sum.push(h('span', null, fmtDur(s.durationMs)));
    if (s.responseSize) { const z = h('span', null, fmtSize(s.responseSize)); z.title = t('receivedBytes', { n: num(s.responseSize) }); sum.push(z); }
    els.respSum.replaceChildren(...sum);
  }
  // Everything else about the exchange: when, how long and by which steps, over which connection,
  // and what intercept or a rule did to it.
  function renderInfo(d, out) {
    const s = d.summary;
    if (!s._http) renderNotHttp(d, out);
    if (s.state === 'error' && s.error) out.push(h('div', 'det-err', `${t('error')}: ${errText(s.error)}`));
    const sum = h('div', 'det-sum');
    const row = (k, v, title) => {
      if (v == null || v === '') return;
      const ve = typeof v === 'string' ? h('span', null, v) : v;
      ve.classList.add('v');
      if (title) ve.title = title;
      sum.append(h('span', 'k', k), ve);
    };
    if (d.timings && typeof d.timings === 'object') {
      row(t('kTiming'), timingOf(d.timings));
      // A line of its own: beside it the next value would have no room.
      for (const e of [...sum.children].slice(-2)) e.classList.add('w');
    }
    if (s.app) {
      const a = h('span', null, vis(s._appName));
      if (s.app.package && s.app.package !== s._appName) a.append(h('span', 'sub', vis(s.app.package)));
      row(t('colApp'), a, `uid ${s.app.uid}`);
    }
    row(t('started'), fmtDateTime(s.startedMs));
    row(t('duration'), s.durationMs != null ? fmtDur(s.durationMs) : '');
    // Both sizes on one line: sent, then received.
    row(t('colSize'), `↑ ${fmtSize(s.requestSize || 0)} · ↓ ${fmtSize(s.responseSize || 0)}`,
      `${t('sentBytes', { n: num(s.requestSize || 0) })}\n${t('receivedBytes', { n: num(s.responseSize || 0) })}`);
    const ver = d.httpVersion ? String(d.httpVersion) : '';
    row(t('connection'), vis(ver && ver !== s.protocol ? `${s.protocol || ''} · ${ver}` : ver || s.protocol || ''));
    if (d.serverAddr) {
      row(t('kServer'), vis(d.serverAddr),
        [t('serverAddr', { a: vis(d.serverAddr) }), d.clientAddr ? t('clientAddr', { a: vis(d.clientAddr) }) : ''].filter(Boolean).join('\n'));
    }
    if (d.tlsSni || d.tlsAlpn || s.scheme === 'https' || s.scheme === 'wss' || s.protocol === 'TLS tunnel') {
      row('TLS', [d.tlsVersion ? vis(d.tlsVersion) : d.tlsSni ? '' : t('tlsYes'), d.tlsCipher ? vis(d.tlsCipher) : '', d.tlsSni ? 'SNI ' + vis(d.tlsSni) : '',
        d.tlsAlpn ? 'ALPN ' + vis(d.tlsAlpn) : ''].filter(Boolean).join(' · '));
    } else if (s._http) row('TLS', t('noTls'));
    if (s.contentType) row(t('colType'), vis(s.contentType), kindName(s._kind));
    if (d.intercept && typeof d.intercept === 'object' && d.intercept.outcome) row(t('kIntercept'), traceText(d.intercept));
    if (s.mock || (d.mockTrace && typeof d.mockTrace === 'object')) {
      const tr = d.mockTrace && typeof d.mockTrace === 'object' ? d.mockTrace : null;
      row(t('kMock'), mkTraceText(tr, s.mock || mkMark(tr && tr.mark)));
    }
    out.push(sum);
    const step = spOfFlow(s.id);
    if (step) out.push(step);
    // Changed while held: what the app sent before the change (the request above shows what went).
    const o = d.intercept && d.intercept.originalRequest;
    if (o && typeof o === 'object') {
      const rows = [[t('colMethod'), vis(o.method)], ['URL', vis(o.url)]];
      for (const x of Array.isArray(o.headers) ? o.headers : []) if (x && typeof x.name === 'string') rows.push([vis(x.name), vis(x.value)]);
      rows.push([t('body'), fmtSize(typeof o.bodyBase64 === 'string' ? b64bytes(o.bodyBase64).length : 0)]);
      out.push(card(t('origRequest'), null, flush(kvTable(rows, 'm hl'))));
    }
    for (const c of [mkOrigRequestCard(d), mkOrigResponseCard(d)]) if (c) out.push(c);
  }
  function timingOf(tm) {
    let steps = [['DNS', tm.dnsMs], ['TCP', tm.connectMs], ['TLS', tm.tlsMs], [t('timeSend'), tm.sendMs],
      [t('timeWait'), tm.waitMs], [t('timeReceive'), tm.receiveMs]]
      .map(([name, ms], i) => ({ name, ms, i })).filter((x) => Number.isFinite(x.ms) && x.ms >= 0);
    if (!steps.length) return null;
    // A step of 0 ms says nothing next to longer ones.
    const long = steps.filter((x) => x.ms > 0);
    if (long.length) steps = long;
    const box = h('span', 'tm');
    const bar = h('span', 'tm-bar');
    bar.setAttribute('aria-hidden', 'true');
    const list = h('span', 'tm-list');
    for (const { name, ms, i } of steps) {
      const part = h('span', 'tm-part tm-' + i);
      part.style.flexGrow = String(ms);
      part.title = `${name}: ${fmtDur(ms)}`;
      bar.append(part);
      const item = h('span', 'tm-item');
      item.append(h('span', 'tm-dot tm-' + i), `${name} ${fmtDur(ms)}`);
      list.append(item);
    }
    if (tm.reused) list.append(h('span', 'tm-item tm-note', t('connReused')));
    box.append(bar, list);
    return box;
  }
  async function copyCurl(id) {
    const gen = authGen;
    try {
      const res = await fetch(`/api/flows/${encodeURIComponent(id)}/curl`, { credentials: 'same-origin', cache: 'no-store', headers: authHeaders() });
      if (gen !== authGen) return;
      if (res.status === 401) { showLogin(); return; }
      if (!res.ok) { toast(t('curlNone'), true); return; }
      const text = await res.text();
      if (gen === authGen) copyCommand(text);
    } catch {
      toast(t('noConn'), true);
    }
  }

  function card(title, count, bodyEl, opts) {
    const c = h('div', 'card' + (opts && opts.warn ? ' warn' : ''));
    const hd = h('div', 'card-h');
    hd.append(h('span', null, title));
    if (count != null) hd.append(h('span', 'n', num(count)));
    c.append(hd);
    if (bodyEl) c.append(bodyEl);
    return c;
  }
  // The colour of a header or a parameter value, as in the app: numbers and true, false and null in
  // theirs, the rest as strings.
  function valueCls(v) {
    const s = v.trim();
    return /^-?\d+(\.\d+)?([eE][+-]?\d+)?$/.test(s) ? 'j-num' : s === 'true' || s === 'false' || s === 'null' ? 'j-bool' : 'j-str';
  }
  // A path with its query, coloured.
  function pathSpans(text) {
    const f = document.createDocumentFragment();
    const q = text.search(/[?#]/), path = q < 0 ? text : text.slice(0, q);
    if (path) f.append(h('span', 'j-str', path));
    if (q < 0) return f;
    f.append(h('span', 'tk-p', text[q]));
    text.slice(q + 1).split('&').forEach((p, i) => {
      if (i) f.append(h('span', 'tk-p', '&'));
      const e = p.indexOf('=');
      f.append(h('span', 'j-key', e < 0 ? p : p.slice(0, e)));
      if (e >= 0) f.append(h('span', 'tk-p', '='), h('span', valueCls(p.slice(e + 1)), p.slice(e + 1)));
    });
    return f;
  }
  // A whole address, coloured as in the app: https green, plain http in the colour of a warning.
  function urlSpans(url) {
    const m = /^(?:([a-zA-Z][a-zA-Z0-9+.-]*)(:\/\/))?([^/?#]*)([\s\S]*)$/.exec(url);
    const f = document.createDocumentFragment();
    if (m[1]) f.append(h('span', /^(https|wss)$/i.test(m[1]) ? 'u-ok' : 'u-warn', m[1]), h('span', 'tk-p', m[2]));
    const port = (/:\d+$/.exec(m[3]) || [''])[0];
    f.append(h('span', 'u-h', m[3].slice(0, m[3].length - port.length)));
    if (port) f.append(h('span', 'j-num', port));
    if (m[4]) f.append(pathSpans(m[4]));
    return f;
  }
  function kvTable(rows, cls) {
    const tb = h('table', 'kv ' + (cls || '')), code = /\bhl\b/.test(cls || '');
    const body = h('tbody');
    for (const [k, v, title] of rows) {
      const tr = h('tr');
      const vt = h('td', code ? valueCls(v) : null, v);
      if (title) vt.title = title;
      tr.append(h('td', null, k), vt);
      body.append(tr);
    }
    tb.append(body);
    return tb;
  }
  function flush(el) { const w = h('div', 'card-b flush'); w.append(el); return w; }
  function lineBox(...parts) { const w = h('div', 'card-b'), l = h('div', 'line'); l.append(...parts); w.append(l); return w; }
  function noneBox(text) { const w = h('div', 'card-b'); w.append(h('span', 'none', text)); return w; }

  function renderNotHttp(d, out) {
    const s = d.summary;
    // A tunnel is explained by where the phone trusts the CA now (/api/status).
    const tunnel = st.caStore === 'system' ? 'ndTunnelPinned' : st.caStore === 'none' ? 'ndTunnelMissing' : 'ndTunnel';
    const why = s.protocol === 'TLS tunnel' ? t(tunnel) : s.protocol === 'TCP' ? t('ndTcp') : t('ndTls');
    const box = h('div', 'card-b');
    box.append(h('div', 'prose', why));
    out.push(card(t('notDecrypted'), null, box));
  }

  const dec = (s) => { try { return decodeURIComponent(s.replace(/\+/g, ' ')); } catch { return s; } };
  function parseQuery(url) {
    const q = url.indexOf('?');
    if (q < 0) return [];
    let s = url.slice(q + 1);
    const hash = s.indexOf('#');
    if (hash >= 0) s = s.slice(0, hash);
    return s.split('&').filter(Boolean).map((p) => {
      const i = p.indexOf('=');
      return i < 0 ? [dec(p), ''] : [dec(p.slice(0, i)), dec(p.slice(i + 1))];
    });
  }
  function renderRespHeaders(d, out) {
    const s = d.summary;
    if (typeof s.status !== 'number') { out.push(h('div', 'det-msg mid', t('noResponse'))); return; }
    out.push(lineBox(h('span', 'tk-p', vis(d.httpVersion || s.protocol || '') + ' '), h('span', 'j-num', String(s.status)), h('span', 'j-str', ' ' + reasonOf(d))));
    const rows = (d.responseHeaders || []).map((x) => [vis(x.name), vis(x.value)]);
    out.push(rows.length ? kvTable(rows, 'm hl') : noneBox(t('noHeaders')));
  }
  function renderResponse(d, out) {
    const s = d.summary;
    if (s.state === 'error' && s.error) out.push(h('div', 'det-err', `${t('error')}: ${errText(s.error)}`));
    if (typeof s.status !== 'number') { if (!out.length) out.push(h('div', 'det-msg mid', t('noResponse'))); return; }
    out.push(bodyCard(s.id, 'response', s.responseSize, s.state === 'active', d));
  }

  // ---------- Body viewer ----------

  // Keyed by the clear epoch too: after the app restarts on the phone the same id names another
  // flow, possibly with a body of the same size.
  async function getBody(id, side, size) {
    const key = `${st.epoch}:${id}:${side}`;
    const hit = bodyCache.get(key);
    if (hit && hit.size === size) { bodyCache.delete(key); bodyCache.set(key, hit); return hit.p; }
    const p = (async () => {
      const res = await api(`/api/flows/${encodeURIComponent(id)}/body/${side}?decode=1`);
      const bytes = new Uint8Array(await res.arrayBuffer());
      return {
        bytes,
        ct: res.headers.get('X-Body-Content-Type') || '',
        decoded: res.headers.get('X-Body-Decoded') === '1',
        truncated: res.headers.get('X-Body-Truncated') === '1',
        an: null,
      };
    })();
    bodyCache.set(key, { size, p });
    p.catch(() => { if (bodyCache.get(key) && bodyCache.get(key).p === p) bodyCache.delete(key); });
    while (bodyCache.size > 8) bodyCache.delete(bodyCache.keys().next().value);
    return p;
  }

  // Raster types go to <img> as blob: URLs; SVG only as a data: URL (see the top of the file).
  const IMAGE_TYPES = ['image/png', 'image/jpeg', 'image/gif', 'image/webp', 'image/svg+xml'];
  function imageMime(ct, b) {
    if (IMAGE_TYPES.includes(ct)) return ct;
    if (ct === 'image/jpg' || ct === 'image/pjpeg') return 'image/jpeg';
    if (ct && !ct.startsWith('image/') && ct !== 'application/octet-stream' && ct !== 'binary/octet-stream') return null;
    if (b.length > 8 && b[0] === 0x89 && b[1] === 0x50 && b[2] === 0x4e && b[3] === 0x47) return 'image/png';
    if (b.length > 3 && b[0] === 0xff && b[1] === 0xd8 && b[2] === 0xff) return 'image/jpeg';
    if (b.length > 6 && b[0] === 0x47 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x38) return 'image/gif';
    if (b.length > 12 && b[0] === 0x52 && b[1] === 0x49 && b[2] === 0x46 && b[3] === 0x46 &&
      b[8] === 0x57 && b[9] === 0x45 && b[10] === 0x42 && b[11] === 0x50) return 'image/webp';
    return null;
  }
  function looksText(b) {
    const n = Math.min(b.length, 8192);
    let bad = 0;
    for (let i = 0; i < n; i++) {
      const c = b[i];
      if (c === 0) return false;
      if (c < 9 || (c > 13 && c < 32)) bad++;
    }
    return bad <= n * 0.02;
  }
  function decodeText(b, ct) {
    const m = /charset\s*=\s*["']?([\w.:-]+)/i.exec(ct);
    let d;
    try { d = new TextDecoder(m ? m[1] : 'utf-8'); } catch { d = new TextDecoder('utf-8'); }
    return d.decode(b);
  }
  // Several JSON documents, one per line.
  function isNdjson(text) {
    const lines = text.split('\n', 60).filter((l) => l.trim());
    if (lines.length < 2) return false;
    for (const l of lines.slice(0, 50)) {
      const lead = l.trimStart()[0];
      if (lead !== '{' && lead !== '[') return false;
      try { JSON.parse(l); } catch { return false; }
    }
    return true;
  }
  function analyze(b) {
    const ct = b.ct.toLowerCase();
    const base = ct.split(';')[0].trim();
    const a = { kind: 'bin', text: null, json: undefined, img: imageMime(base, b.bytes), base, ct, pb: null, textual: false };
    if (!b.bytes.length) { a.kind = 'empty'; return a; }
    a.textual = /^text\/|json|xml|javascript|ecmascript|x-www-form-urlencoded|graphql|yaml|csv|html|svg|multipart\//.test(base);
    if (a.img) {
      a.kind = 'img';
      if (a.img === 'image/svg+xml') a.text = decodeText(b.bytes, ct);
      return a;
    }
    if (a.textual || looksText(b.bytes)) {
      a.text = decodeText(b.bytes, ct);
      const lead = a.text.trimStart()[0];
      if (/ndjson|jsonl|json-seq/.test(base)) a.kind = 'ndjson';
      else if (base.includes('json') || ((lead === '{' || lead === '[') && a.text.length < 8e6)) {
        try { a.json = JSON.parse(a.text); a.kind = 'json'; } catch {
          a.kind = isNdjson(a.text) ? 'ndjson' : base.includes('json') ? 'json' : 'text';
        }
      } else if (base === 'text/event-stream') a.kind = 'sse';
      else if (base.includes('x-www-form-urlencoded')) a.kind = 'form';
      else if (base.startsWith('multipart/')) a.kind = 'multipart';
      else if (/javascript|ecmascript/.test(base)) a.kind = 'js';
      else if (base === 'text/css') a.kind = 'css';
      else if (base.includes('graphql')) a.kind = 'graphql';
      else if (/xml|html|svg/.test(base) || lead === '<') a.kind = 'markup';
      else a.kind = 'text';
    }
    return a;
  }
  // Protobuf without a schema: for protobuf and gRPC types, and for binary bodies that parse as
  // protobuf to the last byte (window.HSProtobuf, from protobuf.js).
  async function analyzeFull(b) {
    const a = analyze(b);
    const P = window.HSProtobuf;
    if (!P || a.kind === 'empty' || a.kind === 'img') return a;
    const typed = P.isProtobufType(a.ct);
    if (!typed && (a.textual || !P.looksBinary(b.bytes))) return a;
    let pb = null;
    try { pb = await P.decodeBody(b.bytes, a.ct); } catch { pb = null; }
    if (pb && pb.messages && pb.messages.length) { a.kind = 'proto'; a.pb = pb; }
    return a;
  }
  function modesFor(a) {
    switch (a.kind) {
      case 'json': return a.json !== undefined ? ['format', 'tree', 'text', 'hex'] : ['format', 'text', 'hex'];
      case 'multipart': return ['format', 'parts', 'text', 'hex'];
      case 'markup': case 'ndjson': case 'sse': case 'form': case 'js': case 'css': case 'graphql':
        return ['format', 'text', 'hex'];
      case 'text': return ['text', 'hex'];
      case 'img': return a.text != null ? ['image', 'format', 'hex'] : ['image', 'hex'];
      case 'proto': return ['proto', 'hex', 'text'];
      case 'bin': return ['hex', 'text'];
      default: return [];
    }
  }

  const HEX = Array.from({ length: 256 }, (_, i) => i.toString(16).padStart(2, '0'));
  function hexDump(b, limit) {
    const n = Math.min(b.length, limit);
    const lines = [];
    for (let off = 0; off < n; off += 16) {
      let hex = '', asc = '';
      for (let k = 0; k < 16; k++) {
        const i = off + k;
        if (i < n) {
          const c = b[i];
          hex += HEX[c] + (k === 7 ? '  ' : ' ');
          asc += c >= 0x20 && c < 0x7f ? String.fromCharCode(c) : '.';
        } else hex += k === 7 ? '    ' : '   ';
      }
      lines.push(off.toString(16).padStart(8, '0') + '  ' + hex + ' ' + asc);
    }
    return lines.join('\n');
  }
  function hexShort(b) {
    const n = Math.min(b.length, 32);
    let out = '';
    for (let i = 0; i < n; i++) out += HEX[b[i]];
    return b.length > n ? out + '…' : out;
  }
  const floatText = (d) => (!isFinite(d) ? String(d) : d === Math.round(d) && Math.abs(d) < 1e15 ? d.toFixed(0) : String(d));

  // JSON pretty printer over tokens, so number literals keep their exact text and broken JSON
  // still comes out readable.
  const JSON_DELIM = new Set([' ', '\n', '\r', '\t', ',', ':', '{', '}', '[', ']', '"']);
  function prettyJson(src, indent) {
    const pad = ' '.repeat(indent || 2);
    const n = src.length;
    const out = [];
    let depth = 0, i = 0;
    const isWs = (c) => c === ' ' || c === '\n' || c === '\r' || c === '\t';
    const skip = (j) => { while (j < n && isWs(src[j])) j++; return j; };
    const nl = () => { out.push('\n' + pad.repeat(depth)); };
    while (i < n) {
      const c = src[i];
      if (isWs(c)) { i++; continue; }
      if (c === '{' || c === '[') {
        const j = skip(i + 1);
        if (src[j] === (c === '{' ? '}' : ']')) { out.push(c + src[j]); i = j + 1; continue; }
        depth++;
        out.push(c);
        nl();
        i++;
      } else if (c === '}' || c === ']') {
        depth = Math.max(0, depth - 1);
        nl();
        out.push(c);
        i++;
      } else if (c === ',') { out.push(','); nl(); i++; }
      else if (c === ':') { out.push(': '); i++; }
      else if (c === '"') {
        let j = i + 1;
        while (j < n && src[j] !== '"') j += src[j] === '\\' ? 2 : 1;
        out.push(src.slice(i, Math.min(j + 1, n)));
        i = j + 1;
      } else {
        let j = i;
        while (j < n && !JSON_DELIM.has(src[j])) j++;
        if (j === i) j++;
        out.push(src.slice(i, j));
        i = j;
      }
    }
    return out.join('');
  }

  // The same tokens as values for the tree: JSON.parse rounds long numbers, drops repeated keys and
  // puts numeric ones first. An object is {pairs: [[key, value]]}, a number {num: its text}. Only
  // for text JSON.parse has taken.
  function jsonNodes(src) {
    const stack = [], n = src.length;
    let root, i = 0;
    const put = (v) => {
      const p = stack[stack.length - 1];
      if (!p) root = v;
      else if (Array.isArray(p)) p.push(v);
      else { p.pairs.push([p.key, v]); p.key = null; }
    };
    while (i < n) {
      const c = src[i];
      if (c === '"') {
        let j = i + 1;
        while (src[j] !== '"') j += src[j] === '\\' ? 2 : 1;
        const s = JSON.parse(src.slice(i, j + 1)), p = stack[stack.length - 1];
        if (p && p.pairs && p.key === null) p.key = s; else put(s);
        i = j + 1;
      } else if (c === '{' || c === '[') {
        const v = c === '[' ? [] : { pairs: [], key: null };
        put(v);
        stack.push(v);
        i++;
      } else if (c === '}' || c === ']') { stack.pop(); i++; }
      else if (JSON_DELIM.has(c)) i++;
      else {
        let j = i;
        while (j < n && !JSON_DELIM.has(src[j])) j++;
        const w = src.slice(i, j);
        put(w === 'null' ? null : w === 'true' ? true : w === 'false' ? false : { num: w });
        i = j;
      }
    }
    return root;
  }
  // XML with one element to a line. Only white space between elements changes: an element with text
  // in it stays as it came, and so does XML that does not add up.
  const XML_RE = /<!--[\s\S]*?-->|<!\[CDATA\[[\s\S]*?\]\]>|<\?[\s\S]*?\?>|<!(?!--|\[CDATA\[)(?:[^<>[\]]|\[[^\]]*\])*>|<\/?[^\s<>!?/](?:[^"'<>]|"[^"]*"|'[^']*')*>|[^<]+/y;
  function prettyXml(src) {
    const root = { at: 0, kids: [], keep: false }, stack = [root];
    XML_RE.lastIndex = 0;
    for (let i = 0; i < src.length; i = XML_RE.lastIndex) {
      const m = XML_RE.exec(src), top = stack[stack.length - 1];
      if (!m || stack.length > 500) return src;
      const w = m[0];
      if (w[0] !== '<' || w.startsWith('<![CDATA[')) {
        if (w[0] === '<' || w.trim()) top.keep = true;
      } else if (w[1] === '/') {
        if (stack.length < 2 || w.slice(2, -1).trim() !== top.name) return src;
        top.end = XML_RE.lastIndex;
        top.close = w;
        stack.pop();
      } else {
        const e = { at: i, end: XML_RE.lastIndex, open: w, kids: [], keep: /\sxml:space\s*=\s*["']preserve/.test(w) };
        top.kids.push(e);
        if (/^<[^!?]/.test(w) && !w.endsWith('/>')) { e.name = /^<([^\s>]+)/.exec(w)[1]; stack.push(e); }
      }
    }
    if (stack.length > 1 || root.keep) return src;
    const out = [];
    const write = (e, pad) => {
      if (e.keep || !e.kids.length) { out.push(pad + src.slice(e.at, e.end)); return; }
      out.push(pad + e.open);
      for (const k of e.kids) write(k, pad + '  ');
      out.push(pad + e.close);
    };
    for (const k of root.kids) write(k, '');
    return out.join('\n');
  }

  // ---------- Syntax highlighting ----------
  //
  // Own tokenizers, line by line with a state carried between lines (comments, strings, tags
  // spanning lines). A tokenizer calls out(cls, text, title) for each token; the text always
  // ends up in textContent. cls null is plain text.

  const LEX = {};
  // A string literal, its escape sequences apart.
  const ESC_RE = /\\(?:u[\da-fA-F]{0,4}|x[\da-fA-F]{0,2}|[\uD800-\uDBFF][\uDC00-\uDFFF]|[\s\S])/g;
  // The same in a form: %XX and +.
  const PCT_RE = /%[\da-fA-F]{2}|\+/g;
  const ENT_RE = /&#?\w{1,10};/g;
  function strOut(out, cls, s, re, title) {
    let at = 0;
    for (const m of s.matchAll(re || ESC_RE)) {
      if (m.index > at) out(cls, s.slice(at, m.index), title);
      out('tk-esc', m[0], title);
      at = m.index + m[0].length;
    }
    if (at < s.length) out(cls, s.slice(at), title);
  }
  const JSON_RE = /"(?:[^"\\]|\\.)*"?|-?\d[\d.eE+-]*|true|false|null|[{}[\],:]|\s+|[^\s"{}[\],:]+/y;
  function lexJson(s, out) {
    const re = JSON_RE;
    re.lastIndex = 0;
    while (re.lastIndex < s.length) {
      const m = re.exec(s);
      if (!m) { out(null, s.slice(re.lastIndex)); return; }
      const w = m[0], c = w.charCodeAt(0);
      let cls;
      if (c === 34) {
        let j = re.lastIndex;
        while (j < s.length && (s[j] === ' ' || s[j] === '\t')) j++;
        strOut(out, s[j] === ':' ? 'j-key' : 'j-str', w);
        continue;
      } else if (c === 45 || (c >= 48 && c <= 57)) cls = 'j-num';
      else if (w === 'true' || w === 'false') cls = 'j-bool';
      else if (w === 'null') cls = 'j-null';
      else if (c === 123 || c === 125 || c === 91 || c === 93 || c === 44 || c === 58) cls = 'tk-p';
      else if (c === 32 || c === 9 || c === 10 || c === 13) cls = null;
      else cls = 'j-bad';
      out(cls, w);
    }
  }
  LEX.json = { line(s, st, out) { lexJson(s, out); return st; } };

  LEX.sse = {
    line(s, st, out) {
      if (s[0] === ':') { out('tk-com', s); return st; }
      const i = s.indexOf(':');
      if (i < 0) { out('j-key', s); return st; }
      const f = s.slice(0, i), v = s.slice(i + 1);
      out('j-key', f);
      out('tk-p', ':');
      const lead = v.trimStart()[0];
      if (f === 'data' && (lead === '{' || lead === '[')) lexJson(v, out);
      else if (v) out(/^ ?\d+$/.test(v) ? 'j-num' : 'j-str', v);
      return st;
    },
  };

  const TAG_RE = /(\s+)|(\/?>|\?>)|([^\s=/>"'?]+)|(=)|(["'])|([\s\S])/y;
  const OPEN_RE = /<([!?/]?)([A-Za-z_:\u0080-\uFFFF][^\s>/<?]*)/y;
  // Text between tags: a value, without the spaces around it.
  function markupText(s, out) {
    const text = s.trim();
    if (!text) { if (s) out(null, s); return; }
    const a = s.indexOf(text);
    if (a) out(null, s.slice(0, a));
    strOut(out, 'j-str', text, ENT_RE);
    if (a + text.length < s.length) out(null, s.slice(a + text.length));
  }
  LEX.markup = {
    // raw: the script or style whose tag is open or whose text this is; t: its type attribute.
    init: () => ({ m: 'text', q: '', raw: '', t: '', an: '', eq: false, sub: null }),
    line(s, st, out) {
      const n = s.length;
      let i = 0;
      while (i < n) {
        if (st.m === 'com' || st.m === 'cdata') {
          const com = st.m === 'com';
          const end = s.indexOf(com ? '-->' : ']]>', i);
          const j = end < 0 ? n : com ? end + 3 : end;
          if (j > i) out(com ? 'x-com' : 'j-str', s.slice(i, j));
          if (end >= 0 && !com) out('x-p', ']]>');
          i = end < 0 ? n : end + 3;
          if (end >= 0) st.m = 'text';
          continue;
        }
        if (st.m === 'raw') {
          const end = s.slice(i).toLowerCase().indexOf('</' + st.raw);
          const part = end < 0 ? s.slice(i) : s.slice(i, i + end);
          const lang = st.raw === 'style' ? 'css' : st.t.includes('json') ? 'json' : !st.t || /javascript|module/.test(st.t) ? 'js' : '';
          if (part && lang) {
            if (!st.sub) st.sub = LEX[lang].init ? LEX[lang].init() : {};
            st.sub = LEX[lang].line(part, st.sub, out) || st.sub;
          } else if (part) out(null, part);
          i += part.length;
          if (end >= 0) { st.m = 'text'; st.raw = ''; st.sub = null; }
          continue;
        }
        if (st.m === 'q') {
          const end = s.indexOf(st.q, i);
          const j = end < 0 ? n : end + 1;
          out('x-val', s.slice(i, j));
          i = j;
          if (end >= 0) st.m = 'tag';
          continue;
        }
        if (st.m === 'tag') {
          TAG_RE.lastIndex = i;
          const m = TAG_RE.exec(s);
          const value = st.eq;
          if (!m[1]) st.eq = false;
          if (m[1]) out(null, m[1]);
          else if (m[2]) {
            out('x-p', m[2]);
            if (m[2] !== '>') st.raw = '';
            st.m = st.raw ? 'raw' : 'text';
          } else if (m[3]) {
            out(value ? 'x-val' : 'x-attr', m[3]);
            if (!value) st.an = m[3].toLowerCase(); else if (st.an === 'type') st.t = m[3].toLowerCase();
          } else if (m[4]) { out('x-p', '='); st.eq = true; }
          else if (m[5]) {
            const end = s.indexOf(m[5], i + 1);
            const j = end < 0 ? n : end + 1;
            out('x-val', s.slice(i, j));
            if (st.an === 'type') st.t = s.slice(i + 1, end < 0 ? n : end).toLowerCase();
            if (end < 0) { st.m = 'q'; st.q = m[5]; }
            i = j;
            continue;
          } else out('x-p', m[6]);
          i = TAG_RE.lastIndex;
          continue;
        }
        const lt = s.indexOf('<', i);
        if (lt < 0) { markupText(s.slice(i), out); break; }
        if (lt > i) markupText(s.slice(i, lt), out);
        if (s.startsWith('<!--', lt)) {
          const end = s.indexOf('-->', lt + 4);
          const j = end < 0 ? n : end + 3;
          out('x-com', s.slice(lt, j));
          i = j;
          if (end < 0) st.m = 'com';
          continue;
        }
        if (s.startsWith('<![CDATA[', lt)) { out('x-p', '<![CDATA['); st.m = 'cdata'; i = lt + 9; continue; }
        OPEN_RE.lastIndex = lt;
        const m = OPEN_RE.exec(s);
        if (!m) { out('j-str', '<'); i = lt + 1; continue; }
        out('x-p', '<' + m[1]);
        out(m[1] === '!' || m[1] === '?' ? 'tk-kw' : 'x-tag', m[2]);
        st.m = 'tag';
        st.t = st.an = '';
        st.eq = false;
        st.raw = !m[1] && /^(script|style)$/i.test(m[2]) ? m[2].toLowerCase() : '';
        i = OPEN_RE.lastIndex;
      }
      return st;
    },
  };

  const JS_KW = new Set(('break case catch class const continue debugger default delete do else export extends finally for ' +
    'function if import in instanceof let new return super switch this throw try typeof var void while with yield async ' +
    'await static').split(' '));
  // After these a '/' starts a regular expression, not a division.
  const JS_RX_AFTER = new Set('return typeof instanceof in new delete void throw case do else yield await'.split(' '));
  const JS_RX = /\/(?![*/])(?:[^\\/[]|\\.|\[(?:[^\]\\]|\\.)*\])+\/[A-Za-z]*/y;
  const JS_LIT = new Set(['true', 'false', 'null', 'undefined', 'NaN', 'Infinity']);
  const JS_RE = /(\/\/.*)|(\/\*)|("(?:[^"\\]|\\.)*"?|'(?:[^'\\]|\\.)*'?)|(`)|(0[xXbBoO][\da-fA-F_]+n?|(?:\d[\d_]*\.?[\d_]*|\.\d[\d_]*)(?:[eE][+-]?\d+)?n?)|([A-Za-z_$][\w$]*)|(\s+)|([\s\S])/y;
  function lexBlock(s, i, endTok, cls, out) {
    const e = s.indexOf(endTok, i);
    const j = e < 0 ? s.length : e + endTok.length;
    out(cls, s.slice(i, j));
    return [j, e >= 0];
  }
  LEX.js = {
    // k: the depth of braces in each open ${} of a template; lp: the last punctuation; rx: whether a
    // regular expression may start here.
    init: () => ({ m: '', k: [], lp: '', rx: true }),
    line(s, st, out) {
      let i = 0;
      const n = s.length;
      while (i < n) {
        if (st.m === 'com') { const [j, end] = lexBlock(s, i, '*/', 'tk-com', out); i = j; if (end) st.m = ''; continue; }
        if (st.m === 'tpl') {
          let j = i;
          while (j < n && s[j] !== '`' && !(s[j] === '$' && s[j + 1] === '{')) j += s[j] === '\\' ? 2 : 1;
          j = Math.min(j, n);
          const end = s[j] === '`';
          if (end || j > i) out('j-str', s.slice(i, end ? j + 1 : j));
          i = end ? j + 1 : j;
          if (end) { st.m = ''; st.rx = false; st.lp = ''; }
          else if (j < n) { out('tk-p', '${'); i = j + 2; st.m = ''; st.k.push(0); st.rx = true; st.lp = ''; }
          continue;
        }
        if (s[i] === '/' && st.rx) {
          JS_RX.lastIndex = i;
          const r = JS_RX.exec(s);
          if (r) { out('j-str', r[0]); i = JS_RX.lastIndex; st.rx = false; st.lp = ''; continue; }
        }
        JS_RE.lastIndex = i;
        const m = JS_RE.exec(s);
        if (!m) { out(null, s.slice(i)); break; }
        i = JS_RE.lastIndex;
        if (m[1]) out('tk-com', m[1]);
        else if (m[2]) { const [j, end] = lexBlock(s, i, '*/', 'tk-com', (c, x) => out(c, '/*' + x)); i = j; if (!end) st.m = 'com'; }
        else if (m[7]) out(null, m[7]);
        else if (m[4]) { out('j-str', '`'); st.m = 'tpl'; }
        else if (m[8]) {
          const c = m[8], top = st.k.length - 1;
          out('tk-p', c);
          if (top >= 0 && c === '{') st.k[top]++;
          if (top >= 0 && c === '}' && st.k[top]-- === 0) { st.k.pop(); st.m = 'tpl'; }
          st.rx = !/[)\]}]/.test(c);
          st.lp = c;
        } else {
          const w = m[6];
          let next = '';
          if (w || m[3]) { let j = i; while (j < n && (s[j] === ' ' || s[j] === '\t')) j++; next = s[j]; }
          const key = next === ':' && (st.lp === '{' || st.lp === ',');
          if (m[3]) strOut(out, key ? 'j-key' : 'j-str', m[3]);
          else if (m[5]) out('j-num', m[5]);
          else out(JS_LIT.has(w) ? 'j-bool' : JS_KW.has(w) ? 'tk-kw' : next === '(' ? 'tk-fn' : key ? 'j-key' : null, w);
          st.rx = !!w && JS_RX_AFTER.has(w);
          st.lp = '';
        }
      }
      return st;
    },
  };

  const CSS_RE = /(\/\*)|("(?:[^"\\]|\\.)*"?|'(?:[^'\\]|\\.)*'?)|(@[\w-]+)|(#[\da-fA-F]{3,8}\b)|(-?(?:\d+\.?\d*|\.\d+)(?:[a-zA-Z%]+)?)|(-{0,2}[A-Za-z_][\w-]*)|(\s+)|([\s\S])/y;
  // Whether the statement at i inside a block is a nested rule (0) or a declaration (1).
  function cssStatement(s, i) {
    for (let j = i; j < s.length; j++) {
      if (s[j] === '{') return 0;
      if (s[j] === ';' || s[j] === '}') return 1;
    }
    return /,\s*$/.test(s) && !s.includes(':', i) ? 0 : 1;
  }
  LEX.css = {
    // mode: 0 a selector or what follows an at-rule, 1 the name of a property, 2 its value.
    init: () => ({ m: '', depth: 0, mode: 0, stmt: true }),
    line(s, st, out) {
      let i = 0;
      const n = s.length;
      while (i < n) {
        if (st.m === 'com') { const [j, end] = lexBlock(s, i, '*/', 'tk-com', out); i = j; if (end) st.m = ''; continue; }
        CSS_RE.lastIndex = i;
        const m = CSS_RE.exec(s);
        if (!m) { out(null, s.slice(i)); break; }
        const at = i;
        i = CSS_RE.lastIndex;
        if (m[7]) { out(null, m[7]); continue; }
        if (m[1]) { const [j, end] = lexBlock(s, i, '*/', 'tk-com', (c, x) => out(c, '/*' + x)); i = j; if (!end) st.m = 'com'; continue; }
        if (st.stmt) { st.mode = st.depth ? cssStatement(s, at) : 0; st.stmt = false; }
        if (m[2]) strOut(out, 'j-str', m[2]);
        else if (m[3]) out('tk-kw', m[3]);
        else if (m[4]) out(st.mode ? 'j-num' : 'x-tag', m[4]);
        else if (m[5]) out('j-num', m[5]);
        else if (m[6]) out(st.mode === 0 ? 'x-tag' : st.mode === 1 ? 'j-key' : s[i] === '(' ? 'tk-fn' : 'j-str', m[6]);
        else {
          const c = m[8];
          const name = !st.mode && (c === '.' || c === '#') ? /^[\w-]+/.exec(s.slice(i, i + 200)) : null;
          const imp = c === '!' ? /^\s*important/.exec(s.slice(i, i + 40)) : null;
          if (name) { out('x-tag', c + name[0]); i += name[0].length; continue; }
          if (imp) { out('tk-kw', c + imp[0]); i += imp[0].length; continue; }
          out('tk-p', c);
          if (c === '{') st.depth++;
          if (c === '}') st.depth = Math.max(0, st.depth - 1);
          if (c === '{' || c === '}' || c === ';') st.stmt = true;
          if (c === ':' && st.mode === 1) st.mode = 2;
        }
      }
      return st;
    },
  };

  const GQL_KW = new Set(('query mutation subscription fragment on schema type input enum interface union scalar directive ' +
    'extend implements repeatable').split(' '));
  const GQL_OP = new Set(['query', 'mutation', 'subscription', 'fragment']);
  const GQL_RE = /(#.*)|(""")|("(?:[^"\\]|\\.)*"?)|(\$[_A-Za-z]\w*)|(@[_A-Za-z]\w*)|(-?\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)|([_A-Za-z]\w*)|(\s+)|(\.\.\.|[\s\S])/y;
  LEX.graphql = {
    // b: open braces; sp: after '...'; op: after the word that starts an operation.
    init: () => ({ m: '', b: 0, sp: false, op: false }),
    line(s, st, out) {
      let i = 0;
      const n = s.length;
      while (i < n) {
        if (st.m === 'block') { const [j, end] = lexBlock(s, i, '"""', 'j-str', out); i = j; if (end) st.m = ''; continue; }
        GQL_RE.lastIndex = i;
        const m = GQL_RE.exec(s);
        if (!m) { out(null, s.slice(i)); break; }
        i = GQL_RE.lastIndex;
        if (m[8]) { out(null, m[8]); continue; }
        const { sp, op } = st;
        st.sp = st.op = false;
        if (m[1]) out('tk-com', m[1]);
        else if (m[2]) { const [j, end] = lexBlock(s, i, '"""', 'j-str', (c, x) => out(c, '"""' + x)); i = j; if (!end) st.m = 'block'; }
        else if (m[3]) strOut(out, 'j-str', m[3]);
        else if (m[4]) out('tk-var', m[4]);
        else if (m[5]) out('tk-kw', m[5]);
        else if (m[6]) out('j-num', m[6]);
        else if (m[7]) {
          let j = i;
          while (j < n && s[j] === ' ') j++;
          const w = m[7];
          let cls = 'j-key'; // a field
          if (w === 'true' || w === 'false' || w === 'null') cls = 'j-bool';
          else if ((!st.b && GQL_KW.has(w)) || (w === 'on' && sp)) { cls = 'tk-kw'; st.op = GQL_OP.has(w); }
          else if (op) cls = 'tk-fn';
          else if (st.b && !sp && w.length > 1 && /^[A-Z]/.test(w) && w === w.toUpperCase()) cls = 'j-bool'; // an enum value
          else if (/^[A-Z]/.test(w)) cls = 'tk-ty';
          else if (s[j] === ':') cls = 'x-attr'; // an alias or an argument
          out(cls, w);
        } else {
          if (m[9] === '{') st.b++;
          if (m[9] === '}') st.b = Math.max(0, st.b - 1);
          st.sp = m[9] === '...';
          out('tk-p', m[9]);
        }
      }
      return st;
    },
  };

  // Form fields, one per line in the Format view; the decoded key and value in the tooltip.
  LEX.form = {
    line(s, st, out) {
      const i = s.indexOf('=');
      const k = i < 0 ? s : s.slice(0, i);
      strOut(out, 'j-key', k, PCT_RE, vis(dec(k)));
      if (i >= 0) {
        out('tk-p', '=');
        const v = s.slice(i + 1);
        if (v) strOut(out, 'j-str', v, PCT_RE, vis(dec(v)));
      }
      return st;
    },
  };

  // Multipart: boundaries, then each part's headers up to the empty line, then its content.
  LEX.multipart = {
    init: (o) => ({ head: false, b: o && o.boundary ? '--' + o.boundary : '' }),
    line(s, st, out) {
      if (!st.b && /^--\S/.test(s)) st.b = s.replace(/--\s*$/, '').trimEnd();
      if (st.b && s.startsWith(st.b) && /^(--)?\s*$/.test(s.slice(st.b.length))) {
        out('tk-bnd', s);
        st.head = !s.slice(st.b.length).startsWith('--');
        return st;
      }
      if (st.head) {
        if (!s.trim()) { st.head = false; return st; }
        const i = s.indexOf(':');
        if (i > 0) { out('j-key', s.slice(0, i)); out('tk-p', ':'); out('j-str', s.slice(i + 1)); } else out(null, s);
        return st;
      }
      out(null, s);
      return st;
    },
  };

  // Highlighted text without line numbers (WebSocket frames).
  function inlineCode(text, lang) {
    const frag = document.createDocumentFragment();
    const lex = LEX[lang];
    const st0 = lex.init ? lex.init() : null;
    let plain = '';
    const out = (cls, s, title) => {
      if (!cls) { plain += s; return; }
      if (plain) { frag.append(visBody(plain)); plain = ''; }
      const e = h('span', cls, visBody(s));
      if (title) e.title = title;
      frag.append(e);
    };
    let st1 = st0;
    const lines = text.split('\n');
    lines.forEach((l, k) => { st1 = lex.line(l, st1, out); if (k < lines.length - 1) plain += '\n'; });
    if (plain) frag.append(visBody(plain));
    return frag;
  }

  // The form body as it is sent, all pairs in a line (the Format view has one per line).
  LEX.formraw = {
    line(s, st, out) {
      s.split('&').forEach((p, i) => {
        if (i) out('tk-p', '&');
        const j = p.indexOf('=');
        if (p) strOut(out, 'j-key', j < 0 ? p : p.slice(0, j), PCT_RE);
        if (j >= 0) { out('tk-p', '='); if (j + 1 < p.length) strOut(out, 'j-str', p.slice(j + 1), PCT_RE); }
      });
      return st;
    },
  };

  // The language of a text being edited: by its Content-Type, else by how it starts.
  function editLang(ct, text) {
    const base = String(ct || '').toLowerCase().split(';')[0].trim();
    if (base.includes('json')) return 'json';
    if (base === 'text/event-stream') return 'sse';
    if (base.includes('x-www-form-urlencoded')) return 'formraw';
    if (base.startsWith('multipart/')) return 'multipart';
    if (/javascript|ecmascript/.test(base)) return 'js';
    if (base === 'text/css') return 'css';
    if (base.includes('graphql')) return 'graphql';
    if (/xml|html|svg/.test(base)) return 'markup';
    const lead = /^\s*([\s\S]?)/.exec(text)[1];
    return lead === '{' || lead === '[' ? 'json' : lead === '<' ? 'markup' : '';
  }

  // ---------- Code editor ----------
  //
  // A textarea cannot colour its text, so its own is transparent and a layer of the same size over
  // it, which takes no clicks, shows the text in colours. Both lie in one cell of a box that
  // scrolls and is resized, so they cannot part. The layer always holds the text as it is, without
  // the replaced control characters of the viewer: one character more and the lines would differ
  // (the field is flagged for them). A key redraws only the lines it changed, and those after them
  // while the state the tokenizer carries from line to line differs.
  const EDIT_LINE = 10000;     // a longer line is plain
  const EDIT_MAX = 300000;     // a longer text is plain
  function codeEdit(ta, langOf) {
    const el = h('div', 'ced');
    // Firefox makes a stop of the Tab key of every box that scrolls.
    el.tabIndex = -1;
    const layer = h('div', 'ced-c notranslate');
    layer.setAttribute('aria-hidden', 'true');
    // The browser's translation would change what is seen and not what is sent.
    layer.translate = false;
    el.append(ta, layer);
    let lines = [], states = [], lang = null, opt = '';
    // states[k]: what the tokenizer carries into line k, as JSON.
    function lineEl(text, lex, state) {
      const ln = h('div');
      if (!lex || text.length > EDIT_LINE) { ln.textContent = text; return [ln, state]; }
      let plain = '';
      const next = lex.line(text, JSON.parse(state), (cls, s) => {
        if (!cls) { plain += s; return; }
        if (plain) { ln.append(plain); plain = ''; }
        const e = document.createElement('span');
        e.className = cls;
        e.textContent = s;
        ln.append(e);
      });
      if (plain) ln.append(plain);
      return [ln, JSON.stringify(next ?? null)];
    }
    function paint() {
      const text = ta.value;
      const [want, ct] = langOf(text);
      const now = text.length > EDIT_MAX ? '' : want;
      const lex = LEX[now] || null;
      const nowOpt = now === 'multipart' ? ctBoundary(ct || '') : '';
      const next = text.split('\n');
      const fresh = lang !== now || opt !== nowOpt || !lines.length;
      if (fresh) {
        lang = now;
        opt = nowOpt;
        lines = [];
        states = [JSON.stringify((lex && lex.init ? lex.init({ boundary: opt }) : null) ?? null)];
        layer.replaceChildren();
      }
      let a = 0;
      while (a < lines.length && a < next.length && lines[a] === next[a]) a++;
      if (a === lines.length && a === next.length) return;
      let z = 0;
      while (z < lines.length - a && z < next.length - a && lines[lines.length - 1 - z] === next[next.length - 1 - z]) z++;
      const shift = next.length - lines.length;
      // The elements that stay after the change, and the states that went into them.
      const after = layer.children[lines.length - z] || null;
      for (let n = lines.length - z - a; n > 0; n--) layer.children[a].remove();
      const oldStates = states;
      states = states.slice(0, a + 1);
      const frag = document.createDocumentFragment();
      let k = a;
      for (; k < next.length - z; k++) {
        const [ln, st1] = lineEl(next[k], lex, states[k]);
        frag.append(ln);
        states.push(st1);
      }
      layer.insertBefore(frag, after);
      for (; k < next.length && states[k] !== oldStates[k - shift]; k++) {
        const [ln, st1] = lineEl(next[k], lex, states[k]);
        layer.children[k].replaceWith(ln);
        states.push(st1);
      }
      for (; k < next.length; k++) states.push(oldStates[k + 1 - shift]);
      lines = next;
    }
    // Scrolls the box to the character: the textarea itself does not scroll.
    function reveal(pos) {
      let k = 0, at = pos;
      while (k < lines.length - 1 && at > lines[k].length) at -= lines[k++].length + 1;
      const ln = layer.children[k];
      if (!ln) return;
      const walk = document.createTreeWalker(ln, NodeFilter.SHOW_TEXT);
      const r = document.createRange();
      r.selectNodeContents(ln);
      for (let n = walk.nextNode(); n; n = walk.nextNode()) {
        if (at < n.length) { r.setStart(n, at); r.setEnd(n, at + 1); break; }
        at -= n.length;
      }
      // An empty line has no text to measure.
      const to = (ln.firstChild ? r : ln).getBoundingClientRect(), box = el.getBoundingClientRect();
      if (to.top < box.top || to.bottom > box.bottom) el.scrollTop += to.top - box.top - box.height / 2;
    }
    // The field is as high as its text, so a page is not the field's height but the box's: on a Mac
    // the keys scroll, elsewhere they move the caret.
    ta.addEventListener('keydown', (e) => {
      if ((e.key !== 'PageUp' && e.key !== 'PageDown') || e.ctrlKey || e.metaKey || e.altKey) return;
      e.preventDefault();
      const down = e.key === 'PageDown';
      if (IS_MAC && !e.shiftKey) { el.scrollTop += (down ? 1 : -1) * (el.clientHeight - 38); return; }
      const back = ta.selectionDirection === 'backward';
      const caret = back ? ta.selectionStart : ta.selectionEnd, fixed = back ? ta.selectionEnd : ta.selectionStart;
      let k = 0, col = caret;
      while (k < lines.length - 1 && col > lines[k].length) col -= lines[k++].length + 1;
      const page = Math.max(1, Math.floor(el.clientHeight / 19) - 2);
      const to = Math.max(0, Math.min(lines.length - 1, k + (down ? page : -page)));
      let pos = to === k ? (down ? lines[to].length : 0) : Math.min(col, lines[to].length);
      for (let i = 0; i < to; i++) pos += lines[i].length + 1;
      if (e.shiftKey) ta.setSelectionRange(Math.min(fixed, pos), Math.max(fixed, pos), pos < fixed ? 'backward' : 'forward');
      else ta.setSelectionRange(pos, pos);
      reveal(pos);
    });
    ta.addEventListener('input', paint);
    paint();
    return { el, paint, reveal };
  }

  // ---------- Code view ----------
  //
  // One div per line: the number comes from CSS (content: attr(data-n)), so it is never selected
  // or copied; leading whitespace sets --ind for the indent guides and the hanging indent of
  // wrapped lines. Large texts go in slices between frames, so the page keeps answering; over
  // PLAIN_MAX the caller shows plain text until asked.

  const PLAIN_MAX = 2000000;
  const LONG_LINE = 20000;
  // fn(ms): the time it may take now (what is left of an idle period, under a long task).
  const later = window.requestIdleCallback
    ? (fn) => requestIdleCallback((dl) => fn(Math.max(8, Math.min(40, dl.timeRemaining() - 2))), { timeout: 100 })
    : (fn) => setTimeout(() => fn(12), 0);
  const CHUNK = 400;   // lines per block: a block off screen is not laid out (content-visibility)
  function indentUnit(lines) {
    let unit = 0;
    for (let k = 0; k < lines.length && k < 400; k++) {
      const m = /^ +/.exec(lines[k]);
      if (m && (!unit || m[0].length < unit)) unit = m[0].length;
    }
    return unit >= 4 ? 4 : 2;
  }
  function codeView(text, lang, opt) {
    const el = h('div', 'cv l-' + lang + (wrapOn() ? '' : ' nowrap'));
    const lines = text.split(/\r?\n/);
    if (lines.length > 1 && lines[lines.length - 1] === '') lines.pop();
    el.style.setProperty('--gut', (String(lines.length).length + 1) + 'ch');
    el.style.setProperty('--iu', ((opt && opt.unit) || indentUnit(lines)) + 'ch');
    const lex = LEX[lang] || null;
    let state = lex && lex.init ? lex.init(opt) : null;
    const plainPunct = lang === 'json';
    let i = 0, cur = null, plain = '';
    const out = (cls, s, title) => {
      if (!cls || (plainPunct && cls === 'tk-p')) { plain += s; return; }
      if (plain) { cur.append(visBody(plain)); plain = ''; }
      const e = document.createElement('span');
      e.className = cls;
      e.textContent = visBody(s);
      if (title) e.title = title;
      cur.append(e);
    };
    function lineEl(k) {
      const line = lines[k];
      const ln = document.createElement('div');
      ln.className = 'ln';
      ln.dataset.n = k + 1;
      let ind = 0, w = 0, c;
      while (ind < line.length && ((c = line.charCodeAt(ind)) === 32 || c === 9)) { w += c === 9 ? 4 : 1; ind++; }
      if (w) ln.style.setProperty('--ind', w);
      if (!line) return ln;
      if (!lex || line.length > LONG_LINE) { ln.textContent = visBody(line); return ln; }
      cur = ln;
      state = lex.line(line, state, out);
      if (plain) { ln.append(visBody(plain)); plain = ''; }
      return ln;
    }
    // Lines go into blocks of CHUNK; the page lays out only the blocks on screen.
    let block = null;
    function step(budget) {
      const t0 = performance.now();
      while (i < lines.length) {
        if (!block || block.childElementCount >= CHUNK) {
          block = document.createElement('div');
          block.className = 'cvc';
          const n = Math.min(CHUNK, lines.length - i);
          block.style.containIntrinsicHeight = `auto ${(n * 19.2).toFixed(0)}px`;
          el.append(block);
        }
        block.append(lineEl(i++));
        if ((i & 31) === 0 && performance.now() - t0 > budget) break;
      }
      return i >= lines.length;
    }
    let finished = false, cancelled = false, resolve;
    const done = new Promise((r) => { resolve = r; });
    const run = (ms) => {
      if (cancelled) { resolve(false); return; }
      if (step(ms)) { finished = true; el.classList.remove('busy'); resolve(true); } else later(run);
    };
    if (step(14)) { finished = true; resolve(true); } else { el.classList.add('busy'); later(run); }
    const v = { el, done, text, lines: lines.length, get finished() { return finished; }, cancel() { cancelled = true; } };
    det.views.add(v);
    return v;
  }

  // Line wrapping and the JSON indent are kept across flows (not sensitive).
  const wrapOn = () => pref.get('wrap', '1') === '1';
  const jsonIndent = () => (pref.get('jsonIndent', '2') === '4' ? 4 : 2);

  // Collapsible JSON tree; children are built when a node is first opened.
  // value: from jsonNodes.
  function jsonTree(value) {
    const root = h('div', 'jt');
    root.append(treeNode(null, value, 0));
    return root;
  }
  // A string as JSON writes it, its escape sequences apart.
  function strSpan(cls, v) {
    const e = h('span', cls);
    strOut((c, s) => e.append(c === cls ? visBody(s) : h('span', c, s)), cls, JSON.stringify(v));
    return e;
  }
  function leafSpan(v) {
    if (v === null) return h('span', 'j-null', 'null');
    if (typeof v === 'string') return strSpan('j-str', v);
    if (typeof v === 'object') return h('span', 'j-num', v.num);
    return h('span', 'j-bool', String(v));
  }
  function treeNode(key, v, depth) {
    const node = h('div', 'jt-n');
    const line = h('div', 'jt-l');
    node.append(line);
    if (key != null) line.append(typeof key === 'number' ? h('span', 'j-key', String(key)) : strSpan('j-key', key), h('span', 'tk-p', ': '));
    if (v === null || typeof v !== 'object' || v.num != null) { line.append(leafSpan(v)); return node; }
    const arr = Array.isArray(v);
    const count = arr ? v.length : v.pairs.length;
    const [o, c] = arr ? ['[', ']'] : ['{', '}'];
    if (!count) { line.append(h('span', 'tk-p', o + c)); return node; }
    const tog = h('span', 'jt-t');
    const sum = h('span', 'jt-sum', ` ${o}…${c} ${arr ? t('items', { n: num(count) }) : t('keys', { n: num(count) })}`);
    line.prepend(tog);
    line.append(h('span', 'tk-p', o), sum);
    let kids = null, close = null, shown = 0, isOpen = false;
    const more = h('div', 'more');
    const addKids = () => {
      const end = Math.min(count, shown + 500);
      for (; shown < end; shown++) {
        const [k, x] = arr ? [shown, v[shown]] : v.pairs[shown];
        kids.insertBefore(treeNode(k, x, depth + 1), more);
      }
      more.hidden = shown >= count;
      more.textContent = t('moreItems', { n: num(count - shown) });
    };
    more.addEventListener('click', addKids);
    // What is not in the page yet, for the search.
    node._rest = () => (arr ? v.slice(shown).map((x, i) => [shown + i, x]) : v.pairs.slice(shown));
    const set = (open) => {
      isOpen = open;
      if (open && !kids) {
        kids = h('div', 'jt-kids');
        kids.append(more);
        close = h('div', 'jt-l tk-p', c);
        node.append(kids, close);
        addKids();
      }
      tog.textContent = open ? '▾' : '▸';
      sum.hidden = open;
      if (kids) { kids.hidden = !open; close.hidden = !open; }
    };
    tog.addEventListener('click', () => set(!isOpen));
    sum.addEventListener('click', () => set(true));
    set(depth < 2 && count <= 200);
    return node;
  }

  const countIn = (hay, needle) => { let n = 0; for (let i = hay.indexOf(needle); i >= 0; i = hay.indexOf(needle, i + needle.length)) n++; return n; };
  // Matches in the parts of a JSON tree not drawn yet, a line of it at a time.
  function countRest(root, needle) {
    let n = 0;
    const todo = [];
    for (const e of root.querySelectorAll('.jt-n')) if (e._rest) for (const x of e._rest()) todo.push(x);
    while (todo.length) {
      const [k, v] = todo.pop(), key = (typeof k === 'number' ? k : JSON.stringify(k)) + ': ';
      const inner = v === null || typeof v !== 'object' || v.num != null ? null : Array.isArray(v) ? v.map((x, i) => [i, x]) : v.pairs;
      n += countIn((key + (inner ? '' : v && v.num != null ? v.num : JSON.stringify(v))).toLowerCase(), needle);
      if (inner) for (const x of inner) todo.push(x);
    }
    return n;
  }

  // Protobuf as a tree: field number, wire type, value; nested messages open on demand.
  function protoView(pb) {
    const root = h('div', 'pb');
    const note = h('div', 'note', pb.guessed ? t('pbGuessed') + ' ' + t('pbNoSchema') : t('pbNoSchema'));
    root.append(note);
    pb.messages.forEach((m, i) => {
      if (pb.messages.length > 1) root.append(h('div', 'pb-msg', `${t('pbMessage', { n: i + 1 })} · ${t('pbFields', { n: num(m.length) })}`));
      const jt = h('div', 'jt');
      pbList(jt, m, 0);
      root.append(jt);
    });
    if (pb.trailers != null) root.append(h('div', 'pb-msg', t('pbTrailers')), h('pre', 'pb-tr', visBody(pb.trailers)));
    return root;
  }
  function pbList(parent, fields, depth) {
    let shown = 0;
    const more = h('div', 'more');
    const add = () => {
      const end = Math.min(fields.length, shown + 500);
      for (; shown < end; shown++) parent.insertBefore(pbNode(fields[shown], depth), more);
      more.hidden = shown >= fields.length;
      more.textContent = t('moreItems', { n: num(fields.length - shown) });
    };
    more.addEventListener('click', add);
    parent.append(more);
    add();
  }
  function pbNode(f, depth) {
    const node = h('div', 'jt-n');
    const line = h('div', 'jt-l');
    node.append(line);
    const v = f.value;
    line.append(h('span', 'pb-no', f.number === 0 ? '?' : String(f.number)));
    const ty = (s) => line.append(h('span', 'pb-ty', s));
    if (typeof v === 'string') { ty('string'); line.append(strSpan('j-str', v)); }
    else if (typeof v === 'number' || typeof v === 'bigint') {
      ty('varint');
      line.append(h('span', 'j-num', String(v)));
      if (typeof v === 'bigint' && v >= 2n ** 63n) line.append(h('span', 'pb-x', ` (int64 ${BigInt.asIntN(64, v)})`));
    } else if (v && v.fixed) {
      ty('fixed' + v.fixed);
      line.append(h('span', 'j-num', String(v.raw)), h('span', 'pb-x', ` · float ${floatText(v.float)}`));
    } else if (v && v.bytes) {
      ty(f.number === 0 ? t('pbCompressed') : 'bytes');
      line.append(h('span', 'pb-x', `(${num(v.bytes.length)}) ${hexShort(v.bytes)}`));
    } else if (v && v.msg) {
      const tog = h('span', 'jt-t');
      const sum = h('span', 'jt-sum', ` {…} ${t('pbFields', { n: num(v.msg.length) })}`);
      line.prepend(tog);
      ty('message');
      line.append(h('span', 'tk-p', '{'), sum);
      let kids = null, close = null, isOpen = false;
      const set = (open) => {
        isOpen = open;
        if (open && !kids) {
          kids = h('div', 'jt-kids');
          pbList(kids, v.msg, depth + 1);
          close = h('div', 'jt-l tk-p', '}');
          node.append(kids, close);
        }
        tog.textContent = open ? '▾' : '▸';
        sum.hidden = open;
        if (kids) { kids.hidden = !open; close.hidden = !open; }
      };
      tog.addEventListener('click', () => set(!isOpen));
      sum.addEventListener('click', () => set(true));
      set(depth < 3);
    }
    return node;
  }

  // Marks every match of q in the text under root, across element boundaries but not across
  // lines of a code view. Returns the marks grouped per match; over: how many more there are.
  function markAll(root, q) {
    const walker = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
    const nodes = [], starts = [], lens = [];
    let full = '', prevLine = null;
    for (let nd = walker.nextNode(); nd; nd = walker.nextNode()) {
      const pe = nd.parentElement;
      if (pe && pe.closest('.more, .jt-t, .jt-sum')) continue;
      const ln = pe ? (pe.className === 'ln' ? pe : pe.parentElement && pe.parentElement.className === 'ln' ? pe.parentElement : null) : null;
      if (ln !== prevLine) { if (prevLine) full += '\n'; prevLine = ln; }
      nodes.push(nd); starts.push(full.length); lens.push(nd.data.length); full += nd.data;
    }
    const hay = full.toLowerCase(), needle = q.toLowerCase(), found = [];
    for (let i = hay.indexOf(needle); i >= 0 && found.length < 5000; i = hay.indexOf(needle, i + needle.length)) found.push(i);
    const groups = new Array(found.length);
    groups.over = found.length < 5000 ? 0 : countIn(hay.slice(found[4999] + needle.length), needle);
    let ni = nodes.length - 1;
    for (let k = found.length - 1; k >= 0; k--) {
      const s = found[k], e = s + needle.length, parts = [];
      while (ni > 0 && starts[ni] >= e) ni--;
      for (let j = ni; j >= 0; j--) {
        const ns = starts[j], ne = ns + lens[j];
        if (ne <= s) break;
        if (ns >= e) continue;
        const node = nodes[j], a = Math.max(s, ns) - ns, b = Math.min(e, ne) - ns;
        if (b < node.data.length) node.splitText(b);
        const mid = a > 0 ? node.splitText(a) : node;
        const mk = document.createElement('mark');
        mid.replaceWith(mk);
        mk.append(mid);
        parts.push(mk);
      }
      groups[k] = parts;
    }
    return groups;
  }
  function unmarkAll(root) {
    const parents = new Set();
    for (const mk of root.querySelectorAll('mark')) { parents.add(mk.parentNode); mk.replaceWith(...mk.childNodes); }
    for (const p of parents) p.normalize();
  }

  // live: the response is still arriving (its size from the list when the body was asked for).
  // d: the flow's details, for the name of a saved file.
  function bodyCard(id, side, size, live, d) {
    const c = h('div', 'card body');
    const hd = h('div', 'card-h');
    hd.append(h('span', null, t('body')));
    const meta = h('span', 'body-meta');
    hd.append(meta);
    c.append(hd);
    const holder = h('div');
    holder.append(h('div', 'det-msg', t('loading')));
    c.append(holder);
    const gen = det.gen, ag = authGen;
    getBody(id, side, size)
      .then((b) => (b.an || (b.an = analyzeFull(b))).then((a) => [b, a]))
      .then(([b, a]) => {
        if (gen !== det.gen || ag !== authGen || !c.isConnected) return;
        setupBody(hd, meta, holder, b, a, side, live ? size : null, { id, d });
      }, (e) => {
        if (gen !== det.gen || is401(e)) return;
        holder.replaceChildren(h('div', 'det-msg', t('loadFailed', { e: e.message })));
      });
    return c;
  }

  function iconBtn(ico, label, onClick, cls) {
    const b = btn('', 'sm icon ' + (cls || ''), onClick, ico);
    b.title = label;
    b.setAttribute('aria-label', label);
    return b;
  }
  function updateGrow(f) {
    const g = det.grow;
    if (!g || !g.flag.isConnected) return;
    g.flag.title = t('growingTitle', { n: fmtSize(f.responseSize || 0) });
    g.btn.hidden = !((f.responseSize || 0) > g.size);
  }

  function setupBody(hd, meta, holder, b, a, side, liveSize, src) {
    meta.textContent = [a.base || '', fmtSize(b.bytes.length)].filter(Boolean).join(' · ');
    meta.title = t('receivedBytes', { n: num(b.bytes.length) }).replace(/^[^:]+: /, '');
    if (b.decoded) { const f = h('span', 'body-flag', t('decoded')); f.title = t('decodedTitle'); hd.append(f); }
    if (b.truncated) { const f = h('span', 'body-flag trunc', t('truncated')); f.title = t('truncatedTitle'); hd.append(f); }
    if (a.pb) { const f = h('span', 'body-flag pbf', t('pbFlag')); f.title = a.pb.guessed ? t('pbGuessed') : t('pbNoSchema'); hd.append(f); }
    if (liveSize != null) {
      const f = h('span', 'body-flag live', t('growing'));
      const rb = iconBtn('replay', t('refreshBody'), () => { det.tabSig = ''; renderDetail(); }, 'ghost');
      hd.append(f, rb);
      det.grow = { flag: f, btn: rb, size: liveSize };
      const live = flowOf(det.id);
      updateGrow(live || { responseSize: liveSize });
    }
    if (a.kind === 'empty') { holder.replaceChildren(noneBox(t('emptyBody'))); restoreKeep(side, null); return; }

    const modes = modesFor(a);
    const saved = bodyState[side] || {};
    let mode = modes.includes(saved.mode) ? saved.mode : modes[0];
    let groups = [], cur = -1, viewUrl = null, cv = null, extra = null, plainText = null, forceHl = false, searchWait = false;
    // The text past what the view shows, and the matches out of sight (there, in branches not opened
    // yet, or past those that are marked).
    let rest = null, unseen = 0;

    const seg = h('div', 'seg');
    const segBtns = modes.map((m) => {
      const sb = h('button', null, t('m_' + m));
      sb.type = 'button';
      sb.addEventListener('click', () => { if (mode !== m) { mode = m; forceHl = false; save(); renderMode(); } });
      seg.append(sb);
      return sb;
    });
    // The bytes the view shows: decoded from the Content-Encoding when the phone could.
    const saveB = iconBtn('down', t('saveBody'), () => {
      const d = src && src.d;
      const headers = d ? (side === 'request' ? d.requestHeaders : d.responseHeaders) : null;
      const url = d ? d.url || (d.summary && d.summary.path) : '';
      saveBlob(b.bytes, bodyFileName(headers, url, src ? src.id : 0, side, b.ct));
      if (b.truncated) toast(t('saveTrunc'), true);
    }, 'ghost');
    hd.append(h('span', 'grow'), seg, saveB);
    let mparts;
    const multiparts = () => (mparts !== undefined ? mparts : (mparts = parseMultipart(b.bytes, b.ct)));
    function partsView() {
      const list = multiparts();
      if (!list || !list.length) return h('div', 'det-msg', t('noParts'));
      const tb = h('table', 'kv m');
      const body = h('tbody');
      list.forEach((p, i) => {
        const tr = h('tr');
        const info = [p.filename != null ? vis(p.filename) : '', vis(p.ct), fmtSize(p.size), p.partial ? t('truncated') : '']
          .filter(Boolean).join(' · ');
        const cell = h('td');
        const row = h('div');
        row.style.display = 'flex';
        row.style.alignItems = 'center';
        row.style.gap = '8px';
        const txt = h('span', null, info);
        txt.style.flex = '1';
        txt.style.minWidth = '0';
        const sb = iconBtn('down', t('savePart'), () => {
          saveBlob(b.bytes.subarray(p.start, p.end), partFileName(p, i, src ? src.id : 0, side));
          if (p.partial || b.truncated) toast(t('saveTrunc'), true);
        }, 'ghost');
        row.append(txt, sb);
        cell.append(row);
        const nameTd = h('td', null, p.name != null ? vis(p.name) : `#${i + 1}`);
        nameTd.style.verticalAlign = cell.style.verticalAlign = 'middle';
        tr.append(nameTd, cell);
        body.append(tr);
      });
      tb.append(body);
      return tb;
    }

    const tools = h('div', 'body-tools');
    const q = h('input', 'input');
    q.type = 'search';
    q.placeholder = t('searchBody');
    q.setAttribute('aria-label', t('searchBody'));
    q.spellcheck = false;
    q.dataset.side = side;
    q.value = saved.query || '';
    const hits = h('span', 'hits');
    const prev = iconBtn('up', t('prevMatch'), () => go(-1));
    const next = iconBtn('chev', t('nextMatch'), () => go(1));
    const wrapB = iconBtn('wrap', t('wrapTitle'), () => {
      pref.set('wrap', wrapOn() ? '0' : '1');
      paintWrap();
    }, 'toggle');
    const indB = btn('', 'sm toggle ind-btn', () => {
      pref.set('jsonIndent', jsonIndent() === 2 ? '4' : '2');
      renderMode();
    });
    const copyB = iconBtn('copy', t('copyBody'), () => copyText(copySource()));
    tools.append(q, hits, prev, next, h('span', 'tsep'), indB, wrapB, copyB);
    const view = h('div');
    holder.replaceChildren(tools, view);

    function paintWrap() {
      const on = wrapOn();
      wrapB.setAttribute('aria-pressed', String(on));
      for (const e of view.querySelectorAll('.cv, pre.code:not(.hex)')) e.classList.toggle('nowrap', !on);
    }
    function save() { bodyState[side] = { mode, query: q.value, cur }; }
    function setCur(i, scroll) {
      if (cur >= 0 && groups[cur]) for (const m of groups[cur]) m.classList.remove('cur');
      cur = i;
      hits.textContent = [groups.length ? `${cur + 1}/${groups.length}` : q.value ? '0' : '', unseen ? t('hitsMore', { n: num(unseen) }) : ''].filter(Boolean).join(' · ');
      if (cur >= 0 && groups[cur]) {
        for (const m of groups[cur]) m.classList.add('cur');
        const last = groups[cur][groups[cur].length - 1];
        if (last && scroll !== false) {
          // A branch of the tree closed again opens for the match in it (a click that goes further
          // would search anew and take these marks away).
          for (let k = last.closest('.jt-kids[hidden]'); k; k = k.parentElement.closest('.jt-kids[hidden]')) k.parentElement.querySelector('.jt-t').dispatchEvent(new Event('click'));
          last.scrollIntoView({ block: 'center', inline: 'nearest' });
        }
      }
      save();
    }
    function go(d) {
      if (!groups.length) return;
      setCur((cur + d + groups.length) % groups.length);
    }
    // keepCur: after a rebuild, the same match again, without scrolling to it.
    function search(keepCur) {
      if (cv && !cv.finished) { searchWait = true; return; }
      unmarkAll(view);
      groups = [];
      const s = q.value;
      if (s && mode !== 'image') groups = markAll(view, s);
      unseen = !s ? 0 : mode === 'tree' ? countRest(view, s.toLowerCase()) : rest ? countIn(rest(s.length - 1).toLowerCase(), s.toLowerCase()) : 0;
      unseen += groups.over || 0;
      const want = keepCur && saved.cur >= 0 && saved.cur < groups.length ? saved.cur : groups.length ? 0 : -1;
      cur = -1;
      setCur(want, !keepCur);
    }
    let qt = 0;
    q.addEventListener('input', () => { save(); clearTimeout(qt); qt = setTimeout(() => search(false), 180); });
    q.addEventListener('keydown', (e) => {
      if (e.key === 'Enter') { e.preventDefault(); clearTimeout(qt); if (!groups.length) search(false); else go(e.shiftKey ? -1 : 1); }
    });

    function copySource() {
      if (mode === 'hex' || (mode === 'image' && a.text == null)) return hexDump(b.bytes, 1 << 20);
      if (mode === 'proto') return window.HSProtobuf.toText(a.pb);
      if (mode === 'format') return plainText != null ? plainText : cv ? cv.text : a.text || '';
      return a.text != null ? a.text : decodeText(b.bytes, b.ct);
    }
    // The text and language of the Format view.
    function formatted() {
      switch (a.kind) {
        case 'json': return [prettyJson(a.text, jsonIndent()), 'json', { unit: jsonIndent() }];
        case 'ndjson': return [a.text, 'json'];
        case 'markup': case 'img':
          // Not HTML: white space between its elements can be seen on the page.
          return [((a.base.includes('xml') && !a.base.includes('html')) || /^\s*<\?xml/.test(a.text)) && a.text.length <= PLAIN_MAX ? prettyXml(a.text) : a.text, 'markup'];
        case 'sse': return [a.text, 'sse'];
        case 'form': return [a.text.split('&').filter(Boolean).join('\n'), 'form'];
        case 'multipart': {
          // The boundary is case-sensitive: from the Content-Type as sent, not lower-cased.
          const m = /boundary\s*=\s*"?([^";]+)"?/i.exec(b.ct);
          return [a.text, 'multipart', { boundary: m ? m[1] : '' }];
        }
        default: return [a.text, a.kind];
      }
    }
    // A code view, or plain text with a button for one when the text is large.
    function codeOrPlain(text, lang, opt, parts) {
      if (text.length > PLAIN_MAX && !forceHl) {
        const note = h('div', 'note');
        note.append(h('span', null, t('bigPlain')), btn(t('highlightAll'), 'sm', () => { forceHl = true; renderMode(); }));
        const pre = h('pre', 'code' + (wrapOn() ? '' : ' nowrap'));
        const cap = 4000000;
        pre.textContent = visBody(text.length > cap ? text.slice(0, cap) : text);
        if (text.length > cap) {
          pre.append(h('span', 'more', t('moreItems', { n: num(text.length - cap) })));
          // back: so many characters before the cut, for a match across it.
          rest = (back) => text.slice(cap - back);
        }
        plainText = text;
        parts.push(note, pre);
        return null;
      }
      const v = codeView(text, lang, opt);
      parts.push(v.el);
      return v;
    }

    function renderMode() {
      for (let k = 0; k < modes.length; k++) segBtns[k].setAttribute('aria-pressed', String(modes[k] === mode));
      if (viewUrl) { if (viewUrl.startsWith('blob:')) { URL.revokeObjectURL(viewUrl); blobs.delete(viewUrl); } viewUrl = null; }
      if (cv) { cv.cancel(); det.views.delete(cv); }
      if (extra) { extra.cancel(); det.views.delete(extra); }
      cv = extra = null;
      plainText = rest = null;
      unseen = 0;
      searchWait = false;
      tools.hidden = mode === 'image';
      seg.hidden = modes.length < 2;
      wrapB.hidden = !(mode === 'format' || mode === 'text');
      indB.hidden = !(mode === 'format' && a.kind === 'json');
      indB.textContent = t('indentN', { n: jsonIndent() });
      indB.title = t('indentTitle');
      const parts = [];
      if (mode === 'format') {
        const [text, lang, opt] = formatted();
        cv = codeOrPlain(text, lang, opt, parts);
        // A GraphQL request in JSON: its query, unescaped and highlighted, under the JSON.
        const gq = a.json && typeof a.json === 'object' && !Array.isArray(a.json) ? a.json.query : null;
        if (typeof gq === 'string' && /^\s*(?:#[^\n]*\n\s*)*(query|mutation|subscription|fragment|\{)/.test(gq) && gq.length < PLAIN_MAX) {
          parts.push(h('div', 'cv-sub', t('graphqlQuery')));
          extra = codeView(gq, 'graphql');
          parts.push(extra.el);
        }
      } else if (mode === 'tree') {
        const tr = jsonTree(jsonNodes(a.text));
        // A branch opened while searching: its matches are marked too.
        tr.addEventListener('click', (e) => { if (q.value && e.target.closest('.jt-t, .jt-sum, .more')) { saved.cur = cur; search(true); } });
        parts.push(tr);
      } else if (mode === 'parts') {
        parts.push(partsView());
      } else if (mode === 'text') {
        const txt = a.text != null ? a.text : decodeText(b.bytes, b.ct);
        cv = codeOrPlain(txt, 'text', null, parts);
      } else if (mode === 'hex') {
        const pre = h('pre', 'code hex', hexDump(b.bytes, 65536));
        if (b.bytes.length > 65536) {
          pre.append(h('span', 'more', t('moreBytes', { n: num(b.bytes.length - 65536) })));
          let all = '';
          const cut = pre.firstChild.data.length;
          rest = (back) => (all || (all = hexDump(b.bytes, b.bytes.length))).slice(cut - back);
        }
        parts.push(pre);
      } else if (mode === 'proto') {
        parts.push(protoView(a.pb));
      } else if (mode === 'image') {
        const wrap = h('div', 'img-wrap');
        // The type is always one of IMAGE_TYPES, never taken from the flow as is. SVG goes in as
        // a data: URL, never a blob: one (see the top of the file).
        if (a.img === 'image/svg+xml') viewUrl = 'data:image/svg+xml;base64,' + bytesB64(b.bytes);
        else { viewUrl = URL.createObjectURL(new Blob([b.bytes], { type: a.img })); blobs.add(viewUrl); }
        const img = h('img');
        img.alt = '';
        img.decoding = 'async';
        img.referrerPolicy = 'no-referrer';
        img.draggable = false;
        const capEl = h('div', 'cap', `${a.img} · ${fmtSize(b.bytes.length)}`);
        img.addEventListener('load', () => { capEl.textContent = `${img.naturalWidth}×${img.naturalHeight} px · ${a.img} · ${fmtSize(b.bytes.length)}`; });
        img.addEventListener('error', () => { img.remove(); capEl.textContent = t('imageFailed'); });
        img.src = viewUrl;
        wrap.append(img, capEl);
        parts.push(wrap);
      }
      view.replaceChildren(...parts);
      paintWrap();
      groups = [];
      cur = -1;
      hits.textContent = '';
      const after = () => {
        if (searchWait || (q.value && mode !== 'image')) search(true);
        restoreKeep(side, q);
      };
      const waits = [cv, extra].filter(Boolean).map((v) => v.done);
      if (waits.length) {
        const mine = cv;
        Promise.all(waits).then(() => { if (cv === mine && view.isConnected) after(); });
      } else after();
    }
    renderMode();
  }

  // ---------- Body files ----------
  //
  // Saving a body or one part of a multipart body as a file. Pure functions over bytes, so they
  // can be tried outside the page.

  // A Content-Type and the extensions that already fit it (the first one is added when none does).
  const CT_EXT = [
    [/^application\/(?:[\w.+-]+\+)?json$/, ['json']],
    [/^application\/(?:x-)?ndjson$|^application\/jsonl?$/, ['ndjson', 'jsonl']],
    [/^text\/html$|^application\/xhtml\+xml$/, ['html', 'htm', 'xhtml']],
    [/^image\/svg\+xml$/, ['svg']],
    [/^(?:application|text)\/(?:[\w.+-]+\+)?xml$/, ['xml']],
    [/^(?:application|text)\/(?:x-)?(?:java|ecma)script$/, ['js', 'mjs']],
    [/^text\/css$/, ['css']],
    [/^text\/csv$/, ['csv']],
    [/^text\/markdown$/, ['md']],
    [/^application\/x-www-form-urlencoded$/, ['txt']],
    [/^(?:application|text)\/(?:x-)?yaml$/, ['yaml', 'yml']],
    [/^application\/pdf$/, ['pdf']],
    [/^application\/(?:x-)?zip(?:-compressed)?$/, ['zip']],
    [/^application\/(?:x-)?gzip$/, ['gz', 'tgz']],
    [/^application\/wasm$/, ['wasm']],
    [/^image\/png$/, ['png']],
    [/^image\/p?jpe?g$/, ['jpg', 'jpeg', 'jpe', 'jfif']],
    [/^image\/gif$/, ['gif']],
    [/^image\/webp$/, ['webp']],
    [/^image\/avif$/, ['avif']],
    [/^image\/(?:x-icon|vnd\.microsoft\.icon)$/, ['ico']],
    [/^audio\/mpeg$/, ['mp3']],
    [/^audio\/(?:x-)?wav$/, ['wav']],
    [/^(?:audio|video)\/ogg$/, ['ogg', 'oga', 'ogv']],
    [/^video\/mp4$/, ['mp4', 'm4v']],
    [/^video\/webm$/, ['webm']],
    [/^(?:font\/woff2|application\/font-woff2)$/, ['woff2']],
    [/^(?:font\/woff|application\/font-woff)$/, ['woff']],
    [/^font\/ttf$|^application\/x-font-ttf$/, ['ttf']],
    [/^font\/otf$/, ['otf']],
    [/^application\/(?:x-)?protobuf$|^application\/grpc/, ['bin', 'pb']],
  ];
  // [extension to add, extensions that fit, specific]: text/plain and octet-stream are not
  // specific, so a name with any extension keeps it.
  function ctExt(ct) {
    const base = String(ct || '').split(';')[0].trim().toLowerCase();
    for (const [re, exts] of CT_EXT) if (re.test(base)) return [exts[0], exts, exts[0] !== 'bin' && exts[0] !== 'txt'];
    if (base.startsWith('text/')) return ['txt', ['txt'], false];
    return ['bin', ['bin'], false];
  }
  const extOf = (name) => { const m = /\.([A-Za-z0-9]{1,8})$/.exec(name); return m ? m[1].toLowerCase() : ''; };
  // fromPath: the name is the end of a URL path, where index.php can answer with JSON.
  function withExt(name, ct, fromPath) {
    const [add, fits, specific] = ctExt(ct);
    const e = extOf(name);
    if (!e) return `${name}.${add}`;
    if (fromPath && specific && !fits.includes(e)) return `${name}.${add}`;
    return name;
  }
  // The parameters of a header like Content-Disposition, keys lower-cased. raw: quoted values
  // as they are, for multipart, where browsers send a Windows path's backslashes unescaped (and
  // a quote as %22).
  function headerParams(v, raw) {
    const out = {};
    const re = raw ? /;\s*([^\s=;]+)\s*=\s*(?:"([^"]*)"?|([^;]*))/g : /;\s*([^\s=;]+)\s*=\s*(?:"((?:[^"\\]|\\.)*)"?|([^;]*))/g;
    let m;
    while ((m = re.exec(';' + String(v || '')))) {
      const k = m[1].toLowerCase();
      if (!(k in out)) out[k] = m[2] != null ? (raw ? m[2] : m[2].replace(/\\(.)/g, '$1')) : m[3].trim();
    }
    return out;
  }
  // RFC 5987: charset'lang'percent-encoded bytes.
  function ext5987(v) {
    const m = /^([\w!#$%&+^`{}~-]*)'[^']*'(.*)$/.exec(v);
    if (!m) return null;
    const cs = m[1].toLowerCase();
    try {
      if (cs === 'utf-8' || cs === '') return decodeURIComponent(m[2]);
      if (cs === 'iso-8859-1' || cs === 'latin1') return m[2].replace(/%([0-9a-f]{2})/gi, (_, x) => String.fromCharCode(parseInt(x, 16)));
    } catch { return null; }
    return null;
  }
  // The file name a Content-Disposition gives, without any directory part.
  function dispositionName(v) {
    if (!v) return '';
    const p = headerParams(';' + String(v).replace(/^[^;]*/, ''));
    let n = (p['filename*'] && ext5987(p['filename*'])) || p.filename || '';
    n = n.split(/[\\/]/).pop();
    return fileNameSafe(n);
  }
  function lastSegment(url) {
    let u = String(url || '').replace(/[?#].*$/, '').replace(/^[a-z][a-z0-9+.-]*:\/\/[^/]*/i, '');
    const seg = u.split('/').filter(Boolean).pop() || '';
    let s = seg;
    try { s = decodeURIComponent(seg); } catch { /* as is */ }
    return fileNameSafe(s);
  }
  // headers: [{name, value}] of that side; url: of the request.
  function bodyFileName(headers, url, id, side, ct) {
    let cd = '';
    for (const x of headers || []) if (String(x.name).toLowerCase() === 'content-disposition') { cd = String(x.value); break; }
    const fromCd = dispositionName(cd);
    if (fromCd) return withExt(fromCd, ct, false);
    const fromPath = lastSegment(url);
    if (fromPath) return withExt(fromPath, ct, true);
    return withExt(`flow-${id}-${side}`, ct, false);
  }

  const NL = 10, CR = 13, DASH = 45;
  function bytesAt(b, needle, i) {
    if (i < 0 || i + needle.length > b.length) return false;
    for (let k = 0; k < needle.length; k++) if (b[i + k] !== needle[k]) return false;
    return true;
  }
  // The next "--boundary" at the start of a line and followed by "--", a line end, white space or
  // the end of the body (so a boundary that is a prefix of a longer one does not match).
  function findDelim(b, delim, from) {
    const first = delim[0];
    for (let i = from; i + delim.length <= b.length; i++) {
      if (b[i] !== first || (i > 0 && b[i - 1] !== NL) || !bytesAt(b, delim, i)) continue;
      const c = b[i + delim.length];
      if (c === undefined || c === DASH || c === CR || c === NL || c === 32 || c === 9) return i;
    }
    return -1;
  }
  const latin1 = (b) => { let s = ''; for (let i = 0; i < b.length; i++) s += String.fromCharCode(b[i]); return s; };
  function partHeaders(raw) {
    let text;
    try { text = new TextDecoder('utf-8', { fatal: true }).decode(raw); } catch { text = latin1(raw); }
    const out = [];
    for (const line of text.split(/\r?\n/)) {
      if (!line) continue;
      if ((line[0] === ' ' || line[0] === '\t') && out.length) { out[out.length - 1].value += ' ' + line.trim(); continue; }
      const i = line.indexOf(':');
      if (i > 0) out.push({ name: line.slice(0, i).trim(), value: line.slice(i + 1).trim() });
    }
    return out;
  }
  // The parts of a multipart body as byte ranges of it: [{name, filename, ct, headers, start,
  // end, size, partial}], or null when no boundary is found. partial: the body ends inside the part.
  function parseMultipart(b, ct) {
    const m = /boundary\s*=\s*(?:"([^"]+)"|([^\s;]+))/i.exec(String(ct || ''));
    let boundary = m ? m[1] || m[2] : '';
    if (!boundary && b.length > 2 && b[0] === DASH && b[1] === DASH) {
      let e = 2;
      while (e < b.length && e < 200 && b[e] !== NL && b[e] !== CR) e++;
      boundary = latin1(b.subarray(2, e)).trim();
    }
    if (!boundary) return null;
    const delim = new TextEncoder().encode('--' + boundary);
    const n = b.length;
    let pos = findDelim(b, delim, 0);
    if (pos < 0) return null;
    const parts = [];
    while (parts.length < 1000) {
      let p = pos + delim.length;
      if (b[p] === DASH && b[p + 1] === DASH) break;
      while (p < n && b[p] !== NL) p++;
      if (p >= n) break;
      p++;
      // A last delimiter without the closing "--", then nothing: no part.
      if (p >= n) break;
      const next = findDelim(b, delim, p);
      let end = n;
      if (next >= 0) {
        end = next - 1;
        if (end > p && b[end - 1] === CR) end--;
        if (end < p) end = p;
      }
      // The headers end at the first empty line; a part may start with one (no headers).
      let hEnd = -1, bStart = end;
      if (b[p] === NL) { hEnd = p; bStart = p + 1; } else if (b[p] === CR && b[p + 1] === NL) { hEnd = p; bStart = p + 2; } else {
        for (let i = p; i < end; i++) {
          if (b[i] !== NL) continue;
          if (b[i + 1] === NL) { hEnd = i + 1; bStart = i + 2; break; }
          if (b[i + 1] === CR && b[i + 2] === NL) { hEnd = i + 1; bStart = i + 3; break; }
        }
      }
      if (bStart > end) bStart = end;
      const headers = partHeaders(b.subarray(p, hEnd < 0 ? end : hEnd));
      let cd = '', pct = '';
      for (const x of headers) {
        const k = x.name.toLowerCase();
        if (k === 'content-disposition' && !cd) cd = x.value;
        else if (k === 'content-type' && !pct) pct = x.value;
      }
      const prm = headerParams(';' + cd.replace(/^[^;]*/, ''), true);
      const filename = cd ? (prm['filename*'] && ext5987(prm['filename*'])) || (prm.filename != null ? prm.filename : null) : null;
      parts.push({
        name: prm.name != null ? prm.name : null, filename, ct: pct, headers,
        start: bStart, end, size: end - bStart, partial: next < 0,
      });
      if (next < 0) break;
      pos = next;
    }
    return parts;
  }
  // The file name to save part i (from 0) under.
  function partFileName(p, i, id, side) {
    const fromFile = p.filename != null ? fileNameSafe(String(p.filename).split(/[\\/]/).pop()) : '';
    if (fromFile) return withExt(fromFile, p.ct, false);
    const fromName = p.name ? fileNameSafe(p.name) : '';
    return withExt(fromName || `flow-${id}-${side}-part${i + 1}`, p.ct || 'text/plain', false);
  }

  // ---------- WebSocket ----------
  //
  // Frames of a live WebSocket are added at the end as they come, not rebuilt.

  function b64bytes(s) {
    try {
      const bin = atob(s || '');
      const out = new Uint8Array(bin.length);
      for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
      return out;
    } catch { return new Uint8Array(0); }
  }
  const utf8 = new TextDecoder('utf-8');
  const WS_LIMIT = 2000;
  function wsItem(m) {
    const bytes = b64bytes(m.payloadBase64);
    const item = h('div', 'ws-m ' + (m.fromClient ? 'tx' : 'rx'));
    const head = h('div', 'ws-h');
    head.append(h('span', 'ws-dir', m.fromClient ? 'TX ↑' : 'RX ↓'), h('span', null, fmtTime(m.timeMs)),
      h('span', null, vis(m.kind)), h('span', null, fmtSize(bytes.length)));
    item.append(head);
    let pre;
    if (m.kind === 'text') {
      const text = utf8.decode(bytes.length > 65536 ? bytes.subarray(0, 65536) : bytes);
      pre = h('pre', 'ws-p');
      const lead = text.trimStart()[0];
      let done = false;
      if ((lead === '{' || lead === '[') && text.length < 20000) {
        try { JSON.parse(text); pre.append(inlineCode(prettyJson(text, 2), 'json')); done = true; } catch { /* not JSON */ }
      }
      if (!done) pre.textContent = visBody(text);
      if (bytes.length > 65536) pre.append(h('span', 'more', t('moreBytes', { n: num(bytes.length - 65536) })));
    } else if (m.kind === 'close' && bytes.length >= 2) {
      pre = h('pre', 'ws-p', `${(bytes[0] << 8) | bytes[1]} ${visBody(utf8.decode(bytes.subarray(2)))}`.trim());
    } else if (bytes.length) {
      pre = h('pre', 'ws-p hex', hexDump(bytes, 4096));
      if (bytes.length > 4096) pre.append(h('span', 'more', t('moreBytes', { n: num(bytes.length - 4096) })));
    }
    if (pre) item.append(pre);
    return item;
  }
  function wsSummary(w, msgs) {
    let tx = 0;
    for (const m of msgs) if (m.fromClient) tx++;
    w.sum.replaceChildren(h('span', null, t('frames', { n: num(msgs.length) })), h('span', null, `TX ${num(tx)}`),
      h('span', null, `RX ${num(msgs.length - tx)}`));
    if (msgs.length > WS_LIMIT) w.sum.append(h('span', null, t('lastFrames', { n: num(WS_LIMIT) })));
    if (w.count) w.count.textContent = num(msgs.length);
  }
  function renderWs(d, out) {
    const msgs = Array.isArray(d.wsMessages) ? d.wsMessages : [];
    if (!msgs.length) { out.push(card(t('tabFrames'), 0, noneBox(t('noFrames')))); return; }
    const sum = h('div', 'ws-sum');
    const sumBox = h('div', 'card-b');
    sumBox.append(sum);
    const list = h('div', 'ws-list');
    const frag = document.createDocumentFragment();
    for (let i = Math.max(0, msgs.length - WS_LIMIT); i < msgs.length; i++) frag.append(wsItem(msgs[i]));
    list.append(frag);
    const c = card(t('tabFrames'), msgs.length, sumBox);
    c.append(list);
    const last = msgs[msgs.length - 1];
    det.ws = { n: msgs.length, first: msgs[0].timeMs, lastT: last.timeMs, lastC: !!last.fromClient, list, sum, count: c.querySelector('.card-h .n') };
    wsSummary(det.ws, msgs);
    out.push(c);
  }
  // New frames at the end only; anything else (frames dropped at the start) is a rebuild.
  function appendWs(d) {
    const w = det.ws, msgs = Array.isArray(d.wsMessages) ? d.wsMessages : [];
    if (!w || !w.list.isConnected || msgs.length < w.n || !msgs.length || msgs[0].timeMs !== w.first) return false;
    const was = msgs[w.n - 1];
    if (!was || was.timeMs !== w.lastT || !!was.fromClient !== w.lastC) return false;
    if (msgs.length === w.n) return true;
    const sc = els.detBody;
    const atEnd = sc.scrollTop + sc.clientHeight >= sc.scrollHeight - 40;
    const frag = document.createDocumentFragment();
    for (let i = Math.max(w.n, msgs.length - WS_LIMIT); i < msgs.length; i++) frag.append(wsItem(msgs[i]));
    w.list.append(frag);
    while (w.list.childElementCount > WS_LIMIT) w.list.firstElementChild.remove();
    const last = msgs[msgs.length - 1];
    w.n = msgs.length;
    w.lastT = last.timeMs;
    w.lastC = !!last.fromClient;
    wsSummary(w, msgs);
    if (atEnd) sc.scrollTop = sc.scrollHeight;
    return true;
  }

  // ---------- Request editor ----------
  //
  // Drafts are requests to send from the phone: new ones, captured ones to edit, and clones.
  // They can hold tokens and passwords, so they live in sessionStorage (gone with the tab, never
  // in localStorage) and are dropped on log out. Values from captured traffic only ever go into
  // .value of inputs and textContent of labels.

  const METHODS = ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'HEAD', 'OPTIONS'];
  const BODY_MODES = ['none', 'text', 'json', 'form', 'mp'];
  const CT_FOR = { json: 'application/json', form: 'application/x-www-form-urlencoded' };
  const MAX_DRAFTS = 50;
  const MAX_POST = 48 * 1024 * 1024;
  const KEEP_BIN = 2 * 1024 * 1024;   // base64 length of a binary body still kept over a reload
  // A file taken as the body, or all files of a multipart form: it goes as base64 (4 bytes for 3)
  // inside the JSON of /api/send, which the phone takes up to MAX_POST, with 1 MB left for the rest.
  const MAX_FILE = Math.floor((MAX_POST - 1024 * 1024) / 4) * 3;
  const TEXT_FILE = 1024 * 1024;      // a text file up to this size can be edited as text
  const DRAFTS_KEY = 'hs.drafts';
  const IS_MAC = /Mac|iPhone|iPad/.test(navigator.platform || navigator.userAgent || '');
  const CTRL_1 = new RegExp(CTRL.source);
  const CTRL_BODY_1 = new RegExp(CTRL_BODY.source);
  const utf8Strict = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true });
  const utf8Enc = new TextEncoder();

  const cmp = { drafts: [], active: null, seq: 0, ui: null, part: 'headers' };
  const session = {
    get() { try { return JSON.parse(sessionStorage.getItem(DRAFTS_KEY) || 'null'); } catch { return null; } },
    set(v) { try { sessionStorage.setItem(DRAFTS_KEY, JSON.stringify(v)); return true; } catch { return false; } },
    clear() { try { sessionStorage.removeItem(DRAFTS_KEY); } catch { /* storage may be off */ } },
  };

  function bytesB64(u8) {
    let s = '';
    for (let i = 0; i < u8.length; i += 0x8000) s += String.fromCharCode.apply(null, u8.subarray(i, i + 0x8000));
    return btoa(s);
  }
  // Text only when the bytes come back unchanged through a textarea: valid UTF-8 (a BOM kept),
  // no NUL or other control characters, and line breaks either all LF or all CRLF.
  function editableText(bytes) {
    let s;
    try { s = utf8Strict.decode(bytes); } catch { return null; }
    if (/[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]/.test(s)) return null;
    if (s.includes('\r') && /(^|[^\r])\n|\r(?!\n)/.test(s)) return null;
    return s;
  }
  function looksJson(s) {
    const lead = s.trimStart()[0];
    if ((lead !== '{' && lead !== '[') || s.length > 8e6) return false;
    try { JSON.parse(s); return true; } catch { return false; }
  }
  // ----- multipart/form-data -----
  //
  // A form field: { kind: 'text', name, value, ct } or { kind: 'file', name, filename, ct, bytes }.
  // filename null: the part has none (a captured part that is not text). The body is built as
  // bytes with CRLF line breaks; name and filename are escaped as browsers do (" CR LF as %22
  // %0D %0A), so a value cannot add headers or parts.
  const mpEsc = (s) => String(s).replace(/"/g, '%22').replace(/\r/g, '%0D').replace(/\n/g, '%0A');
  const safeCt = (s) => String(s || '').replace(/[\u0000-\u001f\u007f]/g, '').trim();
  const BOUNDARY_RE = /^[0-9A-Za-z'()+_,\-./:=?]{1,70}$/;
  function mpBoundary() {
    const a = new Uint8Array(24);
    crypto.getRandomValues(a);
    const abc = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    let s = '';
    for (const x of a) s += abc[x % 62];
    return '----HttpSapsan' + s;
  }
  const mpBytes = (f) => (f.kind === 'file' ? f.bytes : utf8Enc.encode(f.value));
  function buildMultipart(fields, boundary) {
    const chunks = [];
    for (const f of fields) {
      let head = `--${boundary}\r\nContent-Disposition: form-data; name="${mpEsc(f.name)}"`;
      if (f.kind === 'file' && f.filename != null) head += `; filename="${mpEsc(f.filename)}"`;
      const ct = f.kind === 'file' ? safeCt(f.ct) || 'application/octet-stream' : safeCt(f.ct);
      head += '\r\n' + (ct ? `Content-Type: ${ct}\r\n` : '') + '\r\n';
      chunks.push(utf8Enc.encode(head), mpBytes(f), utf8Enc.encode('\r\n'));
    }
    chunks.push(utf8Enc.encode(`--${boundary}--\r\n`));
    const out = new Uint8Array(chunks.reduce((n, c) => n + c.length, 0));
    let at = 0;
    for (const c of chunks) { out.set(c, at); at += c.length; }
    return out;
  }
  // The boundary occurs anywhere in a value (stricter than where it would split the body).
  function mpClash(fields, boundary) {
    const delim = utf8Enc.encode('--' + boundary);
    return fields.some((f) => {
      const b = mpBytes(f);
      for (let i = b.indexOf(DASH); i >= 0; i = b.indexOf(DASH, i + 1)) if (bytesAt(b, delim, i)) return true;
      return false;
    });
  }
  // The fields of a captured multipart/form-data body, or null when it does not parse whole (no
  // boundary in the Content-Type, no closing delimiter, a part without a name). A part without a file name whose bytes are one line
  // of text becomes a text field; any other part a file field with its bytes as they came.
  function mpFields(bytes, ct) {
    if (!/^\s*multipart\/form-data\b/i.test(String(ct || ''))) return null;
    const boundary = ctBoundary(ct);
    const parts = boundary ? parseMultipart(bytes, ct) : null;
    if (!parts || !parts.length) return null;
    // The body must end the last part with the closing delimiter (not cut short after a part).
    let k = parts[parts.length - 1].end;
    if (bytes[k] === CR) k++;
    if (bytes[k] === NL) k++;
    if (!bytesAt(bytes, utf8Enc.encode('--' + boundary + '--'), k)) return null;
    const out = [];
    for (const p of parts) {
      if (p.partial || p.name == null) return null;
      const b = bytes.slice(p.start, p.end);
      const s = p.filename == null && (!p.ct || /^\s*text\/plain\b/i.test(p.ct)) ? editableText(b) : null;
      if (s != null && !/[\r\n]/.test(s)) out.push({ kind: 'text', name: p.name, value: s, ct: p.ct || '' });
      else out.push({ kind: 'file', name: p.name, filename: p.filename, ct: p.ct || '', bytes: b });
    }
    return out;
  }
  const ctBoundary = (v) => { const m = /;\s*boundary\s*=\s*(?:"([^"]*)"|([^;\s]*))/i.exec(v); return m ? m[1] ?? m[2] : ''; };
  const withBoundary = (v, b) => v.replace(/;\s*boundary\s*=\s*(?:"[^"]*"|[^;]*)/gi, '').trim() + '; boundary=' + b;
  function ctHeader(d) {
    for (const x of d.headers) if (x.on && x.name.trim().toLowerCase() === 'content-type') return x;
    return null;
  }

  function hdrVal(d, name) {
    for (const x of d.headers) if (x.on && x.name.trim().toLowerCase() === name) return x.value;
    return null;
  }
  const draftMethod = (d) => d.method.trim().toUpperCase();
  function draftPath(d) {
    const u = d.url.trim();
    const m = /^[a-z][a-z0-9+.-]*:\/\/[^/?#]*/i.exec(u);
    let p = m ? u.slice(m[0].length) : u;
    if (!p || p[0] !== '/') p = '/' + p;
    return p;
  }
  const draftTitle = (d) => (d.copy ? t('copyPrefix') + ' ' : '') + `${draftMethod(d) || '?'} ${draftPath(d)}`;

  function makeDraft(src, opts) {
    const o = opts || {};
    const d = {
      id: ++cmp.seq, copy: !!o.copy, from: Number.isSafeInteger(o.from) ? o.from : null,
      fromKey: typeof o.fromKey === 'string' ? o.fromKey.slice(0, 64) : '',
      // The mark of its request in the collection as the tab read it (coMark); null: not read yet.
      seen: null,
      method: 'GET', url: 'https://', headers: [], mode: 'none', text: '', crlf: false,
      bin: null, binLen: 0, binName: '', ctAuto: '', ctCame: null, mp: [], boundary: '', mpPrev: null, mpDirty: false, lost: 0, truncated: !!o.truncated, cutBody: '', http1: false, busy: false, st: null,
      // The tab: what it was made from (a captured flow, a request of a collection, neither), the
      // flow its answer comes from, and whether it was changed since.
      src: '', flowId: null, flowFk: '', coll: null, into: null, name: '', auth: '', au: null, files: '',
      sentSig: '', sentWas: null, edited: false, preview: false, open: true, wait: false, ro: false, failed: '', base: null, view: 'edit',
    };
    if (!src) return d;
    d.method = typeof src.method === 'string' && src.method ? src.method.toUpperCase() : 'GET';
    d.url = typeof src.url === 'string' ? src.url : '';
    d.headers = (Array.isArray(src.headers) ? src.headers : [])
      .filter((x) => x && typeof x.name === 'string')
      .map((x) => ({ on: !x.disabled, name: x.name, value: x.value == null ? '' : String(x.value) }));
    d.http1 = !!src.http1Only;
    const bytes = b64bytes(typeof src.bodyBase64 === 'string' ? src.bodyBase64 : '');
    if (!bytes.length) { d.truncated = false; return d; }
    const s = editableText(bytes);
    const ctRaw = hdrVal(d, 'content-type') || '';
    const fields = d.truncated ? null : mpFields(bytes, ctRaw);
    if (fields) {
      d.mode = 'mp';
      d.mp = fields;
      d.boundary = ctBoundary(ctRaw);
      if (s != null) { d.crlf = s.includes('\r\n'); d.text = d.crlf ? s.replace(/\r\n/g, '\n') : s; }
      return d;
    }
    if (s == null) {
      d.mode = 'bin';
      d.bin = bytesB64(bytes);
      d.binLen = bytes.length;
      return d;
    }
    d.crlf = s.includes('\r\n');
    d.text = d.crlf ? s.replace(/\r\n/g, '\n') : s;
    const ct = (hdrVal(d, 'content-type') || '').toLowerCase();
    d.mode = ct.includes('json') || looksJson(d.text) ? 'json' : ct.includes('x-www-form-urlencoded') ? 'form' : 'text';
    return d;
  }
  // What is shown in place of the open tab, a finding for one: see "What was found".
  let info = null;
  const activeDraft = () => cmp.drafts.find((x) => x.id === cmp.active) || null;

  // ----- Persistence (sessionStorage only) -----

  let saveTimer = 0;
  function saveSoon() { clearTimeout(saveTimer); saveTimer = setTimeout(saveDrafts, 300); }
  function storedDraft(d, bodies) {
    const o = {
      copy: d.copy, from: d.from, fromKey: d.fromKey, flowId: d.flowId, flowKey: d.flowFk, src: d.src, coll: d.coll, into: d.into, auth: d.auth, au: d.au, seen: d.seen || (typeof d.sentWas === 'string' ? d.sentWas : null), name: d.name,
      edited: d.edited, preview: d.preview, open: d.open, plain: d.src !== '' && !d.edited,
      sent: !!d.sentWas || (!!d.sentSig && d.sentSig === draftSig(d)),
    };
    // An unchanged request is read again from the phone; until then its tab needs a method and an address.
    if (o.plain) return d.src === 'coll' ? Object.assign(o, { method: d.method, url: d.url }) : o;
    Object.assign(o, {
      method: d.method, url: d.url, headers: d.headers, mode: d.mode, text: d.text,
      crlf: d.crlf, http1: d.http1, bin: null, binLen: d.binLen, binName: d.binName, lost: d.lost, truncated: d.truncated, cutBody: d.cutBody,
      mp: [], boundary: d.boundary, ctAuto: d.ctAuto, ctCame: d.ctCame, mpPrev: d.mpPrev, mpDirty: d.mpDirty,
    });
    if (d.mode === 'bin') {
      if (bodies && d.bin && d.bin.length <= KEEP_BIN) o.bin = d.bin;
      else { o.mode = 'none'; o.binLen = 0; o.lost = d.binLen; }
    }
    // Form fields: the text ones always; the bytes of files while they all fit in KEEP_BIN.
    let room = bodies ? KEEP_BIN : 0;
    for (const f of d.mp) {
      if (f.kind === 'text') { o.mp.push({ kind: 'text', name: f.name, value: f.value, ct: f.ct }); continue; }
      const n = Math.ceil(f.bytes.length / 3) * 4;
      const keep = n <= room;
      if (keep) room -= n;
      o.mp.push({ kind: 'file', name: f.name, filename: f.filename, ct: f.ct, size: f.bytes.length, b64: keep ? bytesB64(f.bytes) : null });
    }
    if (!bodies && d.text.length > 65536) {
      if (o.mode !== 'none' && o.mode !== 'mp') { o.mode = 'none'; o.lost = utf8Enc.encode(d.text).length; }
      o.text = '';
    }
    if (!bodies && o.mpPrev && o.mpPrev.text.length > 65536) o.mpPrev = null;
    return o;
  }
  function saveDrafts() {
    clearTimeout(saveTimer);
    saveTimer = 0;
    // Those kept before the reload are still to be read.
    if (!draftsRestored) return;
    // Held drafts are never kept: they live seconds, and a reload must not bring back their tokens.
    const keep = cmp.drafts.filter((x) => !x.held);
    if (!keep.length) { session.clear(); return; }
    const active = keep.findIndex((x) => x.id === cmp.active);
    const snap = (bodies) => ({ v: 2, active, drafts: keep.map((x) => storedDraft(x, bodies)) });
    // Over the storage quota: try again without large bodies, else keep nothing stale.
    if (!session.set(snap(true)) && !session.set(snap(false))) session.clear();
  }
  // Called once the flows of the phone are here: a tab of a flow the phone no longer has goes.
  function restoreDrafts() {
    const s = session.get();
    if (!s || !Array.isArray(s.drafts)) return;
    let active = null;
    s.drafts.forEach((o, i) => {
      if (!o || typeof o !== 'object') return;
      const known = (id, key) => Number.isSafeInteger(id) && typeof key === 'string' && !!key && flowKey(id) === key;
      const coll = o.coll && typeof o.coll === 'object' && typeof o.coll.id === 'string' && typeof o.coll.item === 'string' ? { id: o.coll.id, item: o.coll.item } : null;
      let d;
      if (o.plain) {
        if (o.src === 'flow' && known(o.from, o.fromKey)) d = flowDraft(o.from);
        else if (o.src === 'coll' && coll) d = collDraft(coll, typeof o.name === 'string' ? o.name : '', typeof o.method === 'string' ? o.method.slice(0, 32) : '', typeof o.url === 'string' ? o.url : '');
        else return;
      } else {
        d = makeDraft(null, { copy: o.copy, from: o.from, fromKey: o.fromKey, truncated: o.truncated });
        d.src = o.src === 'flow' || (o.src === 'coll' && coll) ? o.src : '';
        d.coll = coll;
        const to = o.into;
        if (to && typeof to === 'object' && typeof to.id === 'string' && typeof to.name === 'string') {
          d.into = { id: to.id, name: to.name, parent: typeof to.parent === 'string' ? to.parent : null };
          if (typeof to.of === 'string') d.into.of = to.of;
          if (to.auth && typeof to.auth === 'object' && typeof to.auth.type === 'string') d.into.auth = to.auth;
        }
        if (typeof o.auth === 'string') d.auth = o.auth;
        if (o.au && typeof o.au === 'object') d.au = coAu({ authSet: o.au.set, authFrom: o.au.from });
        if (coll && typeof o.seen === 'string') d.seen = o.seen;
        d.name = typeof o.name === 'string' ? o.name : '';
        d.edited = !!o.edited;
        if (typeof o.method === 'string') d.method = o.method.slice(0, 32);
        if (typeof o.url === 'string') d.url = o.url;
        if (Array.isArray(o.headers)) {
          d.headers = o.headers.filter((x) => x && typeof x.name === 'string' && typeof x.value === 'string')
            .map((x) => ({ on: x.on !== false, name: x.name, value: x.value }));
        }
        d.mode = BODY_MODES.includes(o.mode) || o.mode === 'bin' ? o.mode : 'none';
        if (typeof o.text === 'string') d.text = o.text;
        d.crlf = !!o.crlf;
        d.http1 = !!o.http1;
        d.binLen = Number.isSafeInteger(o.binLen) && o.binLen > 0 ? o.binLen : 0;
        d.bin = typeof o.bin === 'string' && /^[A-Za-z0-9+/]*={0,2}$/.test(o.bin) ? o.bin : null;
        if (d.mode === 'bin' && !d.bin) { d.mode = 'none'; d.lost = d.binLen; d.binLen = 0; }
        if (typeof o.binName === 'string') d.binName = o.binName;
        if (Number.isSafeInteger(o.lost) && o.lost > 0) d.lost = o.lost;
        if (typeof o.cutBody === 'string') d.cutBody = o.cutBody;
        if (typeof o.boundary === 'string' && BOUNDARY_RE.test(o.boundary)) d.boundary = o.boundary;
        if (typeof o.ctAuto === 'string') d.ctAuto = o.ctAuto;
        if (o.ctCame && typeof o.ctCame.mode === 'string' && typeof o.ctCame.value === 'string') d.ctCame = { mode: o.ctCame.mode, value: o.ctCame.value };
        d.mpDirty = !!o.mpDirty;
        const pv = o.mpPrev;
        if (pv && typeof pv === 'object' && typeof pv.text === 'string' && typeof pv.formCt === 'string'
          && (pv.ct === null || typeof pv.ct === 'string') && typeof pv.ctAuto === 'string') {
          d.mpPrev = { text: pv.text, crlf: !!pv.crlf, ct: pv.ct, ctAuto: pv.ctAuto, formCt: pv.formCt };
        }
        // A file whose bytes were not kept is dropped and counted as lost.
        for (const f of Array.isArray(o.mp) ? o.mp : []) {
          if (!f || typeof f.name !== 'string') continue;
          const ct = typeof f.ct === 'string' ? f.ct : '';
          if (f.kind === 'text' && typeof f.value === 'string') d.mp.push({ kind: 'text', name: f.name, value: f.value, ct });
          else if (f.kind === 'file' && typeof f.b64 === 'string' && /^[A-Za-z0-9+/]*={0,2}$/.test(f.b64)) {
            d.mp.push({ kind: 'file', name: f.name, filename: typeof f.filename === 'string' ? f.filename : null, ct, bytes: b64bytes(f.b64) });
          } else if (f.kind === 'file' && Number.isSafeInteger(f.size) && f.size > 0) d.lost += f.size;
        }
      }
      if (known(o.flowId, o.flowKey)) { d.flowId = o.flowId; d.flowFk = o.flowKey; }
      if (o.sent && d.flowId != null) {
        // Known once it is read from the phone, unless it changed there.
        if (o.plain) d.sentWas = coll ? o.seen : true;
        else if (!d.lost) d.sentSig = draftSig(d);
      }
      d.preview = !!o.preview;
      d.open = o.open !== false;
      if (d.open && i === s.active) active = d.id;
      cmp.drafts.push(d);
    });
    const first = cmp.drafts.find((x) => x.open);
    // One opened meanwhile stays in front.
    if (cmp.active == null) cmp.active = active != null ? active : first ? first.id : null;
  }
  function clearDrafts() {
    clearTimeout(saveTimer);
    clearTimeout(sigTimer);
    saveTimer = 0;
    reveal.clear();
    cmp.drafts = [];
    cmp.active = null;
    session.clear();
    renderWork();
  }

  // ----- Tabs -----
  //
  // Every request opened is a tab: a captured one, one from a collection, a held one or a new one.
  // It can be changed in place; what it was made from stays as it was. A tab opened by a click in
  // the list gives way to the next one (preview), until it is changed, sent or double-clicked.
  // Closing a tab with changes keeps them under "Drafts".

  // A tab of a captured flow; its parts come from the phone (loadReq).
  function flowDraft(id) {
    const f = flowOf(id);
    const d = makeDraft(null, { from: id, fromKey: flowKey(id) });
    d.src = 'flow';
    d.flowId = id;
    d.flowFk = d.fromKey;
    d.method = f && f._http ? f.method.toUpperCase() : 'GET';
    d.url = f ? `${f.scheme || ''}://${f._hostKey}${f.path}` : '';
    // Neither a WebSocket nor a connection without HTTP can be sent again.
    d.ro = !!f && (!f._http || f.protocol === 'WebSocket');
    d.wait = !d.ro;
    return d;
  }
  function collDraft(coll, name, method, url) {
    const d = makeDraft(null);
    d.src = 'coll';
    d.coll = { id: coll.id, item: coll.item };
    d.name = name;
    d.method = method || 'GET';
    d.url = url;
    d.wait = true;
    return d;
  }
  // The request as it is on the phone, into a tab that shows it for the first time.
  // got: what the phone just said it is, to show at once.
  async function loadReq(d, got) {
    const gen = authGen, coll = got || d.src === 'coll' ? d.coll : null;
    try {
      const c = got || await apiJson(coll ? `/api/collections/${encodeURIComponent(coll.id)}/items/${encodeURIComponent(coll.item)}` : `/api/flows/${encodeURIComponent(d.from)}/compose`);
      if (gen !== authGen) return;
      const req = coll ? c && c.request : c;
      if (!req || typeof req !== 'object') throw new Error('bad request');
      // Whether the phone kept the whole body is in the flow's details.
      if (!coll) await det.done;
      if (gen !== authGen || !d.wait || !cmp.drafts.includes(d)) return;
      const cut = !coll && !!det.d && det.id === d.from && !!det.d.requestBodyTruncated;
      const n = makeDraft(req, { truncated: cut });
      for (const k of ['method', 'url', 'headers', 'mode', 'text', 'crlf', 'bin', 'binLen', 'mp', 'boundary', 'truncated', 'http1']) d[k] = n[k];
      ctCameWith(d);
      // What the body was, to tell later whether it was changed; the flow may be gone by then.
      d.cutBody = d.truncated ? coMark(draftPayload(d).bodyBase64) : '';
      if (coll) {
        if (typeof c.name === 'string') d.name = c.name;
        d.auth = typeof c.auth === 'string' ? c.auth : '';
        d.au = coAu(c);
        d.files = Array.isArray(c.notes) && c.notes.length > 0 ? 'y' : '';
        d.seen = coMark(req);
      }
      d.wait = false;
      d.base = draftSig(d);
      // As it was when it was sent before the page was loaded anew.
      if (d.sentWas && (!coll || d.sentWas === d.seen)) d.sentSig = d.base;
      d.sentWas = null;
      d.view = d.mode === 'bin' ? 'view' : 'edit';
    } catch (e) {
      if (gen !== authGen || is401(e) || !d.wait) return;
      d.wait = false;
      d.failed = e instanceof HttpError && e.status === 404 ? t('gone') : t('loadFailed', { e: e.message });
    }
    if (cmp.active === d.id) keepField(() => renderReq(d)); else renderDraftTabs();
  }
  function draftSig(d) {
    const ends = (s) => s.length + ':' + s.slice(0, 64) + s.slice(-64);
    return JSON.stringify([draftMethod(d), d.url.trim(), d.http1, d.headers.map((x) => [x.on, x.name, x.value]), d.mode,
      d.mode === 'bin' ? [d.binName, ends(d.bin || '')] : d.mode === 'mp' ? d.mp.map((f) => [f.kind, f.name, f.ct, f.kind === 'text' ? f.value : [f.filename, f.bytes.length]])
        : d.mode === 'none' ? '' : [d.crlf, d.text]]);
  }

  const openTabs = () => cmp.drafts.filter((x) => x.open);
  // What "Drafts" lists: changes not sent or saved anywhere else, and requests written here.
  const isDraft = (d) => !d.held && (d.edited || d.src === '');

  function openDetail(id, tab) {
    const f = flowOf(id);
    st.cursor = id;
    if (f && f.hold && ic.held.some((x) => x.hid === f.hold.hid)) { openHeld(f.hold.hid); return; }
    if (tab) det.pref = det.tab = tab;
    const old = cmp.drafts.find((x) => x.flowId === id && x.open) || cmp.drafts.find((x) => x.src === 'flow' && x.from === id && x.flowId === id);
    if (old) { showDraft(old.id); return; }
    openPreview(flowDraft(id));
  }
  // In place of the tab that only previews; else a new one beside the open tab.
  function openPreview(d) {
    d.preview = true;
    const i = cmp.drafts.findIndex((x) => x.preview && x.open && !x.busy);
    if (i >= 0) { cmp.drafts[i] = d; showDraft(d.id); return true; }
    return addDraft(d);
  }
  function pinTab(d) {
    if (!d || !d.preview) return;
    d.preview = false;
    renderDraftTabs();
    saveSoon();
  }

  function renderDraftTabs(scroll) {
    const list = openTabs();
    const tabs = list.map((d) => {
      const on = d.id === cmp.active && !info;
      const tab = h('div', 'dtab' + (on ? ' on' : '') + (d.busy ? ' busy' : '') + (d.preview ? ' preview' : '') + (d.held ? ' held' + (d.held.state === 'held' ? '' : ' ended') : ''));
      const main = h('button', 'dtab-btn');
      main.type = 'button';
      main.setAttribute('role', 'tab');
      main.setAttribute('aria-selected', String(on));
      main.title = (d.held ? t('heldTab') + '\n' : '') + (d.name ? vis(d.name) + '\n' : '') + vis(draftTitle(d)) + '\n' + vis(d.url);
      if (d.held) main.append(h('span', 'dtab-held'));
      const f = d.src === 'flow' ? flowOf(d.from) : null;
      const m = f && !f._http ? PROTO_SHORT[f.protocol] || '?' : draftMethod(d) || '?';
      const label = d.name ? routeName(d.name, m) : f && !f._http ? vis(f._hostKey) : d.url.replace(/^https?:\/\//i, '') ? vis(draftPath(d)) : t('newRequest');
      main.append(h('span', 'badge ' + (f && !f._http ? 'proto' : methodCls(m)), vis(m).slice(0, 10)), h('span', 'dtab-l', label));
      if (d.edited && d.src) { const u = h('span', 'dtab-dot'); u.title = t('changedMark'); main.append(u); }
      main.addEventListener('click', () => { if (cmp.active !== d.id || info) showDraft(d.id); });
      main.addEventListener('dblclick', () => pinTab(d));
      const x = h('button', 'dtab-x');
      x.type = 'button';
      x.title = t('closeTab');
      x.setAttribute('aria-label', t('closeTab'));
      x.append(icon('close'));
      x.addEventListener('click', () => closeDraft(d.id));
      tab.addEventListener('auxclick', (e) => { if (e.button === 1) { e.preventDefault(); closeDraft(d.id); } });
      tab.addEventListener('contextmenu', (e) => { e.preventDefault(); tabMenu(d, e.clientX, e.clientY); });
      tab.append(main, x);
      return tab;
    });
    els.dtabs.replaceChildren(...tabs);
    els.dtabsBar.hidden = !list.length;
    if (scroll) {
      const on = els.dtabs.querySelector('.dtab.on');
      if (on) on.scrollIntoView({ block: 'nearest', inline: 'nearest' });
    }
    renderDraftList();
  }
  function tabMenu(d, x, y) {
    const others = openTabs().filter((o) => o !== d && !o.held);
    openPop([
      { label: t('closeTab'), icon: 'close', onClick: () => closeDraft(d.id) },
      { label: t('closeOthers'), disabled: !others.length, onClick: () => { showDraft(d.id); for (const o of others) closeDraft(o.id); } },
    ], x, y, null);
  }
  function showDraft(id) {
    const d = cmp.drafts.find((x) => x.id === id);
    if (!d) return;
    d.open = true;
    cmp.active = id;
    info = null;
    renderWork();
    saveSoon();
  }
  function addDraft(d) {
    // A look at a request is never refused.
    if (!d.preview && cmp.drafts.filter((x) => !x.preview).length >= MAX_DRAFTS) {
      // The oldest tab with nothing changed in it gives its place; changes are never dropped.
      const i = cmp.drafts.findIndex((x) => !x.edited && !x.preview && !x.held && !x.busy && x.id !== cmp.active);
      if (i < 0) { toast(t('tooManyDrafts'), true); return false; }
      cmp.drafts.splice(i, 1);
    }
    const at = cmp.drafts.findIndex((x) => x.id === cmp.active);
    cmp.drafts.splice(at < 0 ? cmp.drafts.length : at + 1, 0, d);
    showDraft(d.id);
    return true;
  }
  // forget: without keeping the changes under "Drafts".
  function closeDraft(id, forget) {
    const i = cmp.drafts.findIndex((x) => x.id === id);
    if (i < 0) return;
    const d = cmp.drafts[i];
    const tabs = openTabs(), at = tabs.indexOf(d);
    if (!forget && d.edited && !d.held) {
      if (d.open) toast(t('keptDraft'));
      d.open = false;
      d.preview = false;
    } else cmp.drafts.splice(i, 1);
    if (cmp.active === id) {
      const n = tabs[at + 1] || tabs[at - 1];
      cmp.active = n ? n.id : null;
      renderWork();
    } else renderDraftTabs();
    saveSoon();
  }
  function newBlank() {
    if (!addDraft(makeDraft(null))) return;
    const u = cmp.ui && cmp.ui.url;
    if (u) { u.focus(); u.setSelectionRange(u.value.length, u.value.length); }
  }
  els.newReqBtn.addEventListener('click', newBlank);
  els.dtabAdd.addEventListener('click', newBlank);

  // Flows deleted on the phone: their tabs go, but a changed request stays, without the answer.
  function flowsGone(ids) {
    let active = false;
    for (const d of cmp.drafts.slice()) {
      if (d.flowId == null || !ids.has(d.flowId)) continue;
      if (d.id === cmp.active) active = true;
      if (d.src === 'flow' && !d.edited && d.flowId === d.from) {
        const tabs = openTabs(), at = tabs.indexOf(d);
        cmp.drafts.splice(cmp.drafts.indexOf(d), 1);
        if (d.id === cmp.active) { const n = tabs[at + 1] || tabs[at - 1]; cmp.active = n ? n.id : null; }
      } else d.flowId = null;
    }
    if (active) renderWork(); else renderDraftTabs();
    saveSoon();
  }

  // ----- The list of drafts -----

  function renderDraftList() {
    const list = cmp.drafts.filter(isDraft);
    els.draftN.hidden = !list.length;
    els.draftN.textContent = num(list.length);
    if (els.vDrafts.hidden) return;
    els.drEmpty.hidden = list.length > 0;
    els.drEmpty.replaceChildren(h('div', 't', t('noDrafts')), h('div', null, t('draftsHint')));
    els.drList.replaceChildren(...list.map((d) => {
      const r = h('div', 'drow' + (d.id === cmp.active ? ' open' : ''));
      r.setAttribute('role', 'listitem');
      const main = h('button', 'drow-m');
      main.type = 'button';
      const m = draftMethod(d) || '?';
      const host = (/^[a-z]+:\/\/([^/?#]*)/i.exec(d.url.trim()) || ['', ''])[1];
      const two = h('span', 'drow-t');
      two.append(h('span', 'c-path', d.name ? vis(d.name) : host ? vis(draftPath(d)) : t('newRequest')), h('span', 'c-sub', host ? vis(host) : ''));
      main.append(h('span', 'badge ' + methodCls(m) + (m.length > 5 ? ' long' : ''), vis(m).slice(0, 10)), two);
      main.title = vis(d.url);
      main.addEventListener('click', () => showDraft(d.id));
      const x = btn('', 'sm icon ghost', () => { closeDraft(d.id, true); }, 'trash');
      x.title = t('deleteAction');
      x.setAttribute('aria-label', t('deleteAction'));
      r.append(main, x);
      return r;
    }));
  }

  // Called after every edit: drops a stale error, marks the change, refreshes the tab label, saves.
  let sigTimer = 0;
  function changed(d, label) {
    if (d.st && d.st.kind === 'bad' && !d.busy) setStatus(d, null);
    if (d.held && d.held.state === 'held') heldEdited(d);
    const was = d.edited;
    d.edited = true;
    if (d.preview) { d.preview = false; label = true; }
    if (!was) paintNote(d);
    if (label || !was) renderDraftTabs();
    clearTimeout(sigTimer);
    sigTimer = setTimeout(() => {
      if (d.base == null || !cmp.drafts.includes(d)) return;
      const e = draftSig(d) !== d.base;
      if (e !== d.edited) { d.edited = e; paintNote(d); renderDraftTabs(); saveSoon(); }
    }, 250);
    paintReqCounts(d);
    saveSoon();
  }

  // ----- Editor -----

  function flagCtrl(el, body) {
    if (!body) el.classList.toggle('has-var', /\{\{[^{}]{1,200}\}\}/.test(el.value));
    const bad = (body ? CTRL_BODY_1 : CTRL_1).test(el.value);
    if (!bad && !el.classList.contains('has-ctrl')) return;
    el.classList.toggle('has-ctrl', bad);
    el.title = bad ? t('hasCtrl') + (body ? '' : '\n' + vis(el.value).slice(0, 400)) : '';
  }
  function cellInput(value, label, onInput) {
    const e = h('input', 'input');
    e.type = 'text';
    e.spellcheck = false;
    e.autocomplete = 'off';
    e.placeholder = label;
    e.setAttribute('aria-label', label);
    e.value = value;
    flagCtrl(e);
    e.addEventListener('input', () => { flagCtrl(e); onInput(e.value); });
    return e;
  }
  function td(cls, child) {
    const c = h('td', cls);
    if (child) c.append(child);
    return c;
  }
  function delBtn(onClick) {
    const b = btn('', 'sm icon ghost', onClick, 'close');
    b.title = t('remove');
    b.setAttribute('aria-label', t('remove'));
    return b;
  }
  const focusLast = (holder) => { const i = holder.querySelector('tr:last-child input[type="text"]'); if (i) i.focus(); };

  function splitUrl(url) {
    const hash = url.indexOf('#');
    const frag = hash >= 0 ? url.slice(hash) : '';
    const rest = hash >= 0 ? url.slice(0, hash) : url;
    const q = rest.indexOf('?');
    return { base: q >= 0 ? rest.slice(0, q) : rest, query: q >= 0 ? rest.slice(q + 1) : '', frag };
  }
  function parsePairs(s) {
    if (!s) return [];
    return s.split('&').filter(Boolean).map((p) => {
      const i = p.indexOf('=');
      return i < 0 ? { rk: p, rv: '', eq: false } : { rk: p.slice(0, i), rv: p.slice(i + 1), eq: true };
    });
  }
  const joinPairs = (rows) => rows.filter((r) => r.rk || r.rv).map((r) => r.rk + (r.eq || r.rv ? '=' + r.rv : '')).join('&');
  // Query values keep the characters servers read as they are; the rest is percent-encoded.
  const encQuery = (s) => encodeURIComponent(s).replace(/%(?:5B|5D|2C|3A|2F|40|24|3B|3F)/g, (m) => decodeURIComponent(m));
  const encForm = (s) => encodeURIComponent(s).replace(/%20/g, '+');

  // A field of one line drops line breaks, and bytes that are not UTF-8 cannot be decoded: such a
  // text is shown and edited percent-encoded, as it is in the request.
  function keepsRaw(s) {
    try { return /[\r\n]/.test(decodeURIComponent(s)); } catch { return true; }
  }
  // Typed into such a text: only what would end it is encoded.
  const encRaw = (s) => s.replace(/[^\x21-\x7e]+|[&=#"<>]/g, encodeURIComponent);

  // A key/value table over "a=1&b=2". Rows keep their raw text until edited, so a pair nobody
  // touched goes out exactly as it came in.
  function pairsTable(rows, enc, write, show = dec) {
    const tb = h('table', 'etable');
    const body = h('tbody');
    tb.append(body);
    rows.forEach((r, i) => {
      const tr = h('tr');
      const cell = (part, label) => {
        const raw = show === dec && keepsRaw(r[part]);
        return cellInput(raw ? r[part] : show(r[part]), label, (v) => { r[part] = (raw ? encRaw : enc)(v); r.eq = true; write(false); });
      };
      const k = cell('rk', t('hKey')), v = cell('rv', t('hValue'));
      tr.append(td('c-k', k), td('c-v', v), td('c-del', delBtn(() => { rows.splice(i, 1); write(true); })));
      body.append(tr);
    });
    return tb;
  }

  // ----- The open tab -----

  const REQ_TABS = ['params', 'headers', 'cookies', 'body'];
  cmp.part = REQ_TABS.includes(pref.get('reqPart')) ? pref.get('reqPart') : 'headers';

  function renderWork() {
    clearTimeout(jsonTimer);
    const d = activeDraft();
    renderDraftTabs(true);
    renderHeldCard();
    els.wEmpty.hidden = !!d || !!info;
    els.wMain.hidden = !d || !!info;
    renderInfoPane();
    cmp.ui = null;
    if (!d) {
      els.wTop.replaceChildren();
      els.reqBody.replaceChildren();
      closeDetail();
      renderRows();
      renderHeldRows();
      return;
    }
    // The answer first: loadReq waits for the flow's details.
    if (d.flowId != null) {
      st.openId = d.flowId;
      det.done = loadDetail(d.flowId);
    } else {
      closeDetail(d.held ? t('noResponse') : t('respEmpty'));
      det.done = null;
    }
    renderReq(d);
    if (d.wait) loadReq(d);
    renderRows();
    renderHeldRows();
    if (co.loaded) renderColls();
  }
  // The request of the open tab: the address line and the four parts, each kept in the page and
  // shown by its tab.
  function renderReq(d) {
    clearTimeout(jsonTimer);
    const ui = cmp.ui = { d };
    els.wTop.replaceChildren(requestLine(d, ui), metaLine(d, ui));
    const f = d.ro ? flowOf(d.from) : null;
    // A connection without HTTP has no request: its details take the whole place.
    els.wReq.hidden = els.wSplitter.hidden = !!f && !f._http;
    if (d.failed || d.wait) els.reqBody.replaceChildren(h('div', 'det-msg', d.failed || t('loading')));
    else if (d.ro) roParts(d, ui);
    else {
      ui.parts = { params: queryEditor(d, ui), headers: headersEditor(d, ui), cookies: cookieEditor(d, ui), body: bodyEditor(d, ui) };
      els.reqBody.replaceChildren(...REQ_TABS.map((k) => ui.parts[k]));
      updateCtHint(d, ui);
      if (d.mode === 'json') checkJson(d, ui);
    }
    showPart();
    paintReqCounts(d);
    drawStatus(d);
    renderDraftTabs();
  }
  // A WebSocket's request, read only: from the flow's details once they are here.
  function roParts(d, ui) {
    ui.parts = {};
    els.reqBody.replaceChildren(h('div', 'det-msg', t('loading')));
    Promise.resolve(det.done).then(() => {
      if (cmp.ui !== ui || !det.d || det.id !== d.from) return;
      const rows = (list) => (list.length ? kvTable(list.map(([k, v]) => [vis(k), vis(v)]), 'm hl') : noneBox('-'));
      const hs = (det.d.requestHeaders || []).map((x) => [String(x.name), String(x.value)]);
      ui.ro = { params: parseQuery(det.d.url || det.d.summary.path), headers: hs, cookies: cookiePairs(hs.filter(([k]) => k.toLowerCase() === 'cookie').map(([, v]) => v)).map((r) => [r.rk, r.rv]) };
      for (const k of REQ_TABS) { const w = h('div', 'card'); w.append(k === 'body' ? noneBox(t('noBody')) : rows(ui.ro[k])); ui.parts[k] = w; }
      els.reqBody.replaceChildren(...REQ_TABS.map((k) => ui.parts[k]));
      showPart();
      paintReqCounts(d);
    });
  }
  function showPart() {
    const ui = cmp.ui;
    for (const b of els.reqTabs) b.setAttribute('aria-selected', String(b.dataset.rt === cmp.part));
    els.reqBody.classList.toggle('is-body', cmp.part === 'body');
    if (!ui || !ui.parts) return;
    for (const k of REQ_TABS) if (ui.parts[k]) ui.parts[k].hidden = k !== cmp.part;
    if (cmp.part === 'cookies' && ui.kHold) drawCookies(ui.d, ui);
    // The code editor measures its lines only while it is shown.
    if (cmp.part === 'body' && ui.code) ui.code.paint();
  }
  for (const b of els.reqTabs) {
    b.addEventListener('click', () => {
      cmp.part = b.dataset.rt;
      pref.set('reqPart', cmp.part);
      els.reqBody.scrollTop = 0;
      showPart();
    });
  }
  function paintReqCounts(d) {
    const ui = cmp.ui;
    if (!ui || ui.d !== d) return;
    const n = { params: 0, headers: 0, cookies: 0, body: '' };
    if (ui.ro) for (const k of ['params', 'headers', 'cookies']) n[k] = ui.ro[k].length;
    else if (!d.wait && !d.ro && !d.failed) {
      n.params = ui.qRows ? ui.qRows.length : 0;
      n.headers = d.headers.filter((x) => x.on).length;
      n.cookies = cookiePairs(cookieValues(d)).length;
      if (d.mode === 'bin') n.body = fmtSize(d.binLen);
      else if (d.mode === 'mp') n.body = d.mp.length ? num(d.mp.length) : '';
      else if (d.mode !== 'none' && d.text) n.body = '●';
    }
    for (const b of els.reqTabs) { const v = n[b.dataset.rt]; b.querySelector('.n').textContent = typeof v === 'number' ? (v ? num(v) : '') : v; }
  }

  // Under the address: what is known of the answer, whether the request was changed, the state of
  // sending, and how the two parts lie.
  function metaLine(d, ui) {
    const line = h('div', 'w-meta');
    ui.note = h('span', 'w-note');
    ui.status = h('div', 'send-status');
    ui.status.setAttribute('role', 'status');
    const seg = h('div', 'seg');
    for (const k of ['col', 'row']) {
      const b = h('button', null, t(k === 'col' ? 'layCol' : 'layRow'));
      b.type = 'button';
      b.addEventListener('click', () => setLayout(k));
      seg.append(b);
    }
    line.append(det.meta, ui.note, h('span', 'grow'), ui.status, seg);
    ui.lay = seg;
    fitLayout();
    paintNote(d);
    return line;
  }
  function paintNote(d) {
    const ui = cmp.ui;
    if (!ui || ui.d !== d || !ui.note) return;
    const kids = [];
    const own = d.coll || d.into;
    if (own) {
      const c = co.list.find((x) => x.id === own.id);
      if (c) kids.push(h('span', null, vis(c.name)));
      if (d.auth) kids.push(h('span', null, t('coAuth', { a: d.auth })));
    }
    if (d.http1) { const p = h('span', 'pill', 'HTTP/1.1'); p.title = t('http1Title'); kids.push(p); }
    if (d.edited && !d.held && (d.src === 'flow' || d.coll)) {
      const back = h('button', 'lnk', t('revert'));
      back.type = 'button';
      back.addEventListener('click', () => revertDraft(d));
      kids.push(h('span', 'w-changed', t(d.coll ? 'changedSaved' : 'changedKept')), back);
    }
    ui.note.replaceChildren(...kids);
    if (ui.save) ui.save.classList.toggle('primary-line', d.edited);
  }
  // Back to the request as it was, with the answer it had.
  function revertDraft(d) {
    if (d.busy) return;
    if (d.src === 'flow') {
      if (flowKey(d.from) !== d.fromKey) { toast(t('gone'), true); return; }
      d.flowId = d.from;
      d.flowFk = d.fromKey;
      d.sentId = null;
      d.sentSig = '';
    }
    if (d.src === '' && !d.coll) return;
    if (d.src === '') d.src = 'coll';
    clearTimeout(sigTimer);
    Object.assign(d, { wait: true, edited: false, failed: '', st: null, lost: 0, binName: '', ctAuto: '', mpPrev: null, mpDirty: false });
    renderWork();
    saveSoon();
  }

  // How the request and the answer lie in the workspace, and the place of the divider.
  const lay = { dir: pref.get('layout') === 'row' ? 'row' : 'col', col: Number(pref.get('splitCol')) || 38, row: Number(pref.get('splitRow')) || 44 };
  function fitLayout() {
    // Side by side needs room for both; the choice waits for a wider window.
    const wide = els.work.clientWidth >= 720, dir = lay.dir === 'row' && wide ? 'row' : 'col';
    if (cmp.ui && cmp.ui.lay) {
      const [col, row] = cmp.ui.lay.children;
      col.setAttribute('aria-pressed', String(dir === 'col'));
      row.setAttribute('aria-pressed', String(dir === 'row'));
      row.disabled = !wide;
      row.title = wide ? '' : t('layNarrow');
    }
    els.wSplit.className = 'w-split ' + (dir === 'row' ? 'side' : 'col');
    els.wReq.style.flexBasis = lay[dir] + '%';
    els.wSplitter.setAttribute('aria-orientation', dir === 'row' ? 'vertical' : 'horizontal');
    els.wSplitter.setAttribute('aria-valuenow', String(Math.round(lay[dir])));
    return dir;
  }
  function setLayout(dir) { lay.dir = dir; pref.set('layout', dir); fitLayout(); }
  function setSplit(dir, v, save) {
    if (v != null) lay[dir] = Math.max(15, Math.min(80, v));
    fitLayout();
    if (save) pref.set(dir === 'row' ? 'splitRow' : 'splitCol', lay[dir].toFixed(1));
  }

  function requestLine(d, ui) {
    const wrap = h('div', 'reqwrap');
    const line = h('div', 'reqline');
    const box = h('div', 'urlbox');
    const url = h('input', 'url-in');
    const urlW = h('div', 'url-w'), urlC = h('div', 'url-c');
    urlW.append(url, urlC);
    const paintUrl = ui.paintUrl = () => {
      urlC.replaceChildren(...(url.value ? [urlSpans(vis(url.value))] : []));
      urlC.style.transform = `translateX(${-url.scrollLeft}px)`;
    };
    url.addEventListener('scroll', () => { urlC.style.transform = `translateX(${-url.scrollLeft}px)`; });
    url.type = 'text';
    url.spellcheck = false;
    url.autocomplete = 'off';
    url.setAttribute('aria-label', 'URL');
    url.value = d.url;
    if (d.ro) {
      const f = flowOf(d.from);
      const m = f && f._http ? f.method.toUpperCase() : (f && PROTO_SHORT[f.protocol]) || '?';
      url.readOnly = true;
      box.append(h('span', 'url-m ' + (f && f._http ? methodCls(m) : ''), vis(m)), urlW);
      paintUrl();
      line.append(box, moreBtn(d));
      ui.send = h('button');
      ui.url = url;
      wrap.append(line);
      return wrap;
    }
    const sel = h('select', 'input method-sel');
    sel.setAttribute('aria-label', t('methodLabel'));
    for (const m of METHODS) sel.append(new Option(m, m));
    sel.append(new Option(t('customMethod'), '*'));
    const custom = h('input', 'input method-custom');
    custom.type = 'text';
    custom.spellcheck = false;
    custom.autocomplete = 'off';
    custom.maxLength = 32;
    custom.placeholder = t('methodPh');
    custom.setAttribute('aria-label', t('methodLabel'));
    const known = METHODS.includes(draftMethod(d));
    sel.value = known ? draftMethod(d) : '*';
    custom.value = known ? '' : d.method;
    custom.hidden = known;
    const paint = () => {
      const m = draftMethod(d);
      sel.className = 'input method-sel ' + methodCls(m);
      custom.classList.toggle('invalid', !/^[A-Za-z]*$/.test(m));
    };
    sel.addEventListener('change', () => {
      if (sel.value === '*') { custom.hidden = false; d.method = custom.value; custom.focus(); }
      else { custom.hidden = true; d.method = sel.value; }
      paint();
      changed(d, true);
    });
    custom.addEventListener('input', () => { d.method = custom.value; paint(); flagCtrl(custom); changed(d, true); });

    url.placeholder = 'https://example.com/path?a=1';
    url.addEventListener('input', () => {
      // A whole address pasted after the ready "https://".
      const twice = /^https?:\/\/(?=https?:\/\/)/i.exec(url.value);
      if (twice) url.value = url.value.slice(twice[0].length);
      d.url = url.value;
      paintUrl();
      box.classList.remove('invalid');
      flagCtrl(url);
      if (!d.wait) {
        ui.qRows = parsePairs(splitUrl(d.url).query);
        drawQuery(d, ui);
        updateHdrNotes(d, ui);
      }
      changed(d, true);
    });
    // Until the rest of the request is here nothing can be changed or sent.
    sel.disabled = url.readOnly = !!(d.wait || d.failed);
    box.append(sel, custom, urlW);
    paintUrl();
    ui.box = box;
    const send = btn(t('send'), 'primary send-btn', () => sendDraft(d));
    send.title = `${t('send')} (${IS_MAC ? '⌘' : 'Ctrl'}+Enter)`;
    line.append(box);
    // A held draft: the decisions take the place of "Send" (heldBar, below the line).
    if (!d.held) {
      line.append(send);
      if (d.coll || d.into) {
        ui.save = btn(t('mkSave'), 'send-btn', () => saveToItem(d));
        ui.save.title = `${t('mkSave')} (${IS_MAC ? '⌘' : 'Ctrl'}+S)`;
        line.append(ui.save);
      } else {
        ui.mock = btn(t('actShort_mock'), 'send-btn', () => mkFromFlow(d.flowId));
        ui.mock.title = t('mkFromFlow');
        ui.mock.hidden = d.flowId == null;
        line.append(ui.mock);
      }
    }
    line.append(moreBtn(d));
    Object.assign(ui, { sel, custom, url, send });
    paint();
    flagCtrl(url);
    flagCtrl(custom);
    wrap.append(line);
    if (d.held) wrap.append(heldBar(d, ui));
    return wrap;
  }
  function moreBtn(d) {
    const b = btn('', 'icon send-btn', (e) => {
      e.stopPropagation();
      if (pop.anchor === b) { closePop(); return; }
      const r = b.getBoundingClientRect();
      openPop(draftMenu(d), r.right - 260, r.bottom + 4, b);
    }, 'more');
    b.title = t('moreActions');
    b.setAttribute('aria-label', t('moreActions'));
    b.setAttribute('aria-haspopup', 'menu');
    return b;
  }
  // Seen less: sending the captured request byte for byte, copies, exports, collections, deleting.
  function draftMenu(d) {
    const id = d.flowId, s = id != null ? flowOf(id) : null;
    const items = [];
    if (!d.ro && !d.held && !d.wait) {
      if (s) items.push({ label: replaying.has(s._fk) ? t('replaying') : t('replay'), icon: 'replay', disabled: replaying.has(s._fk), title: t('replayTitle'), onClick: () => replayFlow(id) });
      if (!d.failed) items.push({ label: t('clone'), icon: 'clone', onClick: () => cloneDraft(d) },
        { label: t('coSaveTo'), icon: 'folder', onClick: () => saveDraftTo(d) }, { sep: true });
    }
    items.push({ label: t('copyUrl'), icon: 'copy', onClick: () => copyText(d.url) });
    // The phone's command while the editor still has what was sent (a collection's variables are
    // filled in there), else one of what is in the editor.
    const live = !d.ro && !d.wait && !d.failed;
    if (s && s._http && (!live || (d.src === 'flow' && d.flowId === d.from ? !d.edited : d.sentSig === draftSig(d)))) items.push({ label: t('copyCurl'), icon: 'term', onClick: () => copyCurl(id) });
    else if (live) items.push({ label: t('copyCurl'), icon: 'term', disabled: !!validateDraft(d), onClick: () => copyCommand(draftCurl(d)) });
    if (s) {
      items.push({ label: t('exportOne'), icon: 'down', onClick: () => exportHar([id], `${id}-${stamp()}`) });
      const ep = `${s.method.toUpperCase()} ${s.path.split('?')[0]}`;
      if (s._http) items.push({ label: t('postmanNode'), icon: 'down', onClick: () => openPostman([id], 1, ep, `${s.method.toUpperCase()} ${s._hostKey}${s.path.split('?')[0]}`) });
      // A mock copies a whole response, not one still arriving; without one it starts from the request.
      if (s._http && s.protocol !== 'WebSocket') {
        const answered = typeof s.status === 'number';
        items.push({ sep: true }, { label: t(answered ? 'mkFromFlow' : 'mkFromReq'), icon: 'clone', disabled: answered && (s.state === 'active' || s.state === 'error'), onClick: () => mkFromFlow(id) });
      }
    }
    if (!d.ro && !d.held && !d.wait) {
      items.push({ sep: true }, { check: true, label: t('http1Only'), checked: d.http1, title: t('http1Title'), onChange: (on) => { d.http1 = on; if (cmp.ui && cmp.ui.d === d) updateHdrNotes(d, cmp.ui); changed(d); paintNote(d); } });
    }
    // The copy of a saved finding goes with the finding.
    if (s && id >= 0) items.push({ sep: true }, { label: t('deleteOne'), icon: 'trash', danger: true, onClick: () => deleteFlows([id], false) });
    return items;
  }
  // The request in the editor as a command, written as the phone writes it (export.rs, curl).
  function draftCurl(d) {
    if (d.mode === 'mp') mpPrepare(d, cmp.ui && cmp.ui.d === d ? cmp.ui : null, false);
    const p = draftPayload(d), q = (s) => `'${s.replace(/'/g, "'\\''")}'`;
    const out = ['curl'], has = (n) => p.headers.some((x) => x.name.toLowerCase() === n);
    // With a body curl would send POST.
    // For HEAD it would wait for a body unless told so.
    if (p.method === 'HEAD' && !p.bodyBase64) out.push('-I');
    else if (p.method !== 'GET' || p.bodyBase64) out.push('-X ' + p.method);
    // curl reads [ ] { } in an address as a pattern.
    if (/[[\]{}]/.test(p.url)) out.push('--globoff');
    out.push(q(p.url));
    const host = (/^https?:\/\/(?:[^/?#]*@)?([^/?#]*)/.exec(p.url) || ['', ''])[1];
    for (const x of p.headers) {
      const n = x.name.toLowerCase();
      if (n === 'content-length' || (n === 'host' && x.value.trim().toLowerCase() === host.toLowerCase())) continue;
      out.push('-H ' + q(x.value.trim() ? `${x.name}: ${x.value}` : x.name + ';'));
    }
    if (p.bodyBase64) {
      let text = null;
      try { text = utf8Strict.decode(b64bytes(p.bodyBase64)); } catch { /* not text */ }
      // Else curl names a type of its own.
      if (!has('content-type')) out.push("-H 'Content-Type:'");
      out.push(text == null ? '--data-binary @body.bin' : '--data-raw ' + q(text));
    }
    if (has('accept-encoding')) out.push('--compressed');
    if (d.http1) out.push('--http1.1');
    return out.join(' \\\n  ');
  }
  // A second tab with the same request, to try another variant beside the first.
  function cloneDraft(d) {
    // The variables and the authorization of the collection and the folder go with it too.
    let into = d.into && { ...d.into };
    if (d.coll) {
      const { id, item } = d.coll, c = co.list.find((x) => x.id === id), at = coFind(c, item);
      into = { id, name: c ? c.name : '', parent: at && at.up ? at.up.id : null, of: item };
    }
    const n = makeDraft(null, { copy: true, from: d.from, fromKey: d.fromKey, truncated: d.truncated });
    for (const k of ['method', 'url', 'mode', 'text', 'crlf', 'bin', 'binLen', 'binName', 'ctAuto', 'ctCame', 'boundary', 'http1', 'mpDirty', 'cutBody']) n[k] = d[k];
    n.headers = d.headers.map((x) => ({ ...x }));
    n.mp = d.mp.map((x) => ({ ...x }));
    n.into = into;
    n.auth = d.auth;
    n.au = d.au;
    coTake(n, co.list.find((x) => into && x.id === into.id));
    n.edited = true;
    addDraft(n);
  }

  // ----- Cookies -----
  //
  // The Cookie header as a table; a change is written back to the header (HTTP/2 may split it into
  // several: they become one).

  const cookieHdr = (x) => x.on && x.name.trim().toLowerCase() === 'cookie';
  const cookieValues = (d) => d.headers.filter(cookieHdr).map((x) => x.value);
  function cookiePairs(values) {
    const out = [];
    for (const v of values) {
      for (const part of v.split(';')) {
        const p = part.trim();
        if (!p) continue;
        const i = p.indexOf('=');
        out.push(i < 0 ? { rk: p, rv: '', eq: false } : { rk: p.slice(0, i), rv: p.slice(i + 1), eq: true });
      }
    }
    return out;
  }
  function cookieEditor(d, ui) {
    const c = h('div', 'card');
    ui.kHold = h('div');
    const foot = h('div', 'card-f');
    foot.append(btn(t('addCookie'), 'sm ghost', () => { ui.kRows.push({ rk: '', rv: '', eq: true }); paintCookies(d, ui); focusLast(ui.kHold); }, 'plus'));
    c.append(ui.kHold, foot);
    drawCookies(d, ui);
    return c;
  }
  function drawCookies(d, ui) { ui.kRows = cookiePairs(cookieValues(d)); paintCookies(d, ui); }
  function paintCookies(d, ui) {
    ui.kHold.replaceChildren();
    if (!ui.kRows.length) return;
    const same = (s) => s;
    ui.kHold.append(pairsTable(ui.kRows, same, (redraw) => {
      const v = ui.kRows.filter((r) => r.rk || r.rv).map((r) => r.rk + (r.eq || r.rv ? '=' + r.rv : '')).join('; ');
      const first = d.headers.find(cookieHdr);
      d.headers = d.headers.filter((x) => !cookieHdr(x) || (x === first && v));
      if (first) first.value = v; else if (v) d.headers.push({ on: true, name: 'Cookie', value: v });
      drawHeaders(d, ui);
      if (redraw) paintCookies(d, ui);
      changed(d);
    }, same));
  }

  // The body as it went: the viewers of the answer (formatted, tree, hex, protobuf, image).
  const canSee = (d) => d.src === 'flow' && !d.edited && d.flowId === d.from && d.mode !== 'none';
  function bodySeg(d, ui) {
    const seg = h('div', 'seg');
    for (const k of ['edit', 'view']) {
      const b = h('button', null, t(k === 'edit' ? 'modeEdit' : 'modeView'));
      b.type = 'button';
      b.setAttribute('aria-pressed', String((d.view === 'view') === (k === 'view')));
      b.addEventListener('click', () => { d.view = k; drawBody(d, ui); updateCtHint(d, ui); });
      seg.append(b);
    }
    return seg;
  }
  function drawSent(d, ui) {
    const f = flowOf(d.from);
    const c = bodyCard(d.from, 'request', f ? f.requestSize : 0, false, det.d);
    // The switch and the viewer's own buttons share one line.
    ui.bHd.hidden = true;
    c.firstChild.prepend(bodySeg(d, ui));
    ui.bHold.replaceChildren(c);
  }
  function redrawSent() {
    const ui = cmp.ui;
    if (ui && ui.bHold && ui.d.view === 'view' && canSee(ui.d) && det.id === ui.d.from) drawSent(ui.d, ui);
  }

  function queryEditor(d, ui) {
    const c = h('div', 'card');
    ui.qHold = h('div');
    const foot = h('div', 'card-f');
    foot.append(btn(t('addParam'), 'sm ghost', () => {
      ui.qRows.push({ rk: '', rv: '', eq: true });
      drawQuery(d, ui);
      focusLast(ui.qHold);
    }, 'plus'));
    c.append(ui.qHold, foot);
    ui.qRows = parsePairs(splitUrl(d.url).query);
    drawQuery(d, ui);
    return c;
  }
  function drawQuery(d, ui) {
    paintReqCounts(d);
    ui.qHold.replaceChildren();
    if (!ui.qRows.length) return;
    ui.qHold.append(pairsTable(ui.qRows, encQuery, (redraw) => {
      const p = splitUrl(d.url);
      const q = joinPairs(ui.qRows);
      d.url = p.base + (q ? '?' + q : '') + p.frag;
      ui.url.value = d.url;
      ui.paintUrl();
      ui.box.classList.remove('invalid');
      flagCtrl(ui.url);
      if (redraw) drawQuery(d, ui);
      changed(d, true);
    }));
  }

  function headersEditor(d, ui) {
    const c = h('div', 'card');
    ui.hHold = h('div');
    const foot = h('div', 'card-f');
    foot.append(btn(t('addHeader'), 'sm ghost', () => {
      d.headers.push({ on: true, name: '', value: '' });
      drawHeaders(d, ui);
      changed(d);
      focusLast(ui.hHold);
    }, 'plus'));
    ui.hostNote = h('div', 'ehint warn');
    ui.clNote = h('div', 'ehint', t('clAuto'));
    c.append(ui.hHold, foot, ui.hostNote, ui.clNote);
    drawHeaders(d, ui);
    return c;
  }
  function drawHeaders(d, ui) {
    paintReqCounts(d);
    ui.hHold.replaceChildren();
    if (d.headers.length) {
      const tb = h('table', 'etable');
      const body = h('tbody');
      tb.append(body);
      d.headers.forEach((x, i) => {
        const tr = h('tr', x.on ? null : 'off');
        const on = h('input');
        on.type = 'checkbox';
        on.checked = x.on;
        on.title = t('hOn');
        on.setAttribute('aria-label', t('hOn'));
        on.addEventListener('change', () => { x.on = on.checked; tr.className = x.on ? '' : 'off'; headersChanged(d, ui); });
        const n = cellInput(x.name, t('hName'), (v) => { x.name = v; headersChanged(d, ui); });
        const v = cellInput(x.value, t('hValue'), (v) => { x.value = v; headersChanged(d, ui); });
        const del = delBtn(() => { d.headers.splice(i, 1); drawHeaders(d, ui); headersChanged(d, ui); });
        tr.append(td('c-on', on), td('c-k', n), td('c-v', v), td('c-del', del));
        body.append(tr);
      });
      ui.hHold.append(tb);
    }
    updateHdrNotes(d, ui);
  }
  function headersChanged(d, ui) {
    updateHdrNotes(d, ui);
    updateCtHint(d, ui);
    if (ui.code) ui.code.paint();
    changed(d);
  }
  function updateHdrNotes(d, ui) {
    if (!ui.hostNote) return;
    const parts = [];
    const host = hdrVal(d, 'host');
    const m = /^(https?):\/\/(?:[^/?#\s@]*@)?([^/?#\s]*)/i.exec(d.url.trim());
    if (host != null && host.trim() && m) {
      const https = m[1].toLowerCase() === 'https';
      const def = https ? ':443' : ':80';
      const norm = (s) => { s = s.trim().toLowerCase(); return s.endsWith(def) ? s.slice(0, -def.length) : s; };
      if (norm(host) !== norm(m[2])) {
        parts.push(h('span', null, t('hostDiff', { h: vis(host.trim()), u: vis(m[2]) })));
        // Over HTTP/2 the phone sends :authority from the URL and drops Host.
        if (https && !d.http1) {
          parts.push(h('span', null, t('hostH2')), btn(t('http1Only'), 'sm', () => {
            d.http1 = true;
            updateHdrNotes(d, ui);
            changed(d);
            paintNote(d);
          }));
        }
      }
    }
    ui.hostNote.hidden = !parts.length;
    ui.hostNote.replaceChildren(...parts);
    ui.clNote.hidden = hdrVal(d, 'content-length') == null;
  }

  let jsonTimer = 0;
  function bodyEditor(d, ui) {
    const c = h('div', 'card');
    ui.bHd = h('div', 'card-h');
    ui.bHold = h('div');
    c.append(ui.bHd, ui.bHold);
    // A file dropped on the body: it becomes the body, or file fields of a multipart form.
    const isFiles = (e) => !!e.dataTransfer && [...e.dataTransfer.types].includes('Files');
    const mark = (on) => { c.style.outline = on ? '2px dashed var(--primary)' : ''; c.style.outlineOffset = on ? '-2px' : ''; };
    c.addEventListener('dragover', (e) => {
      if (!isFiles(e)) return;
      e.preventDefault();
      e.dataTransfer.dropEffect = 'copy';
      mark(true);
    });
    c.addEventListener('dragleave', (e) => { if (!c.contains(e.relatedTarget)) mark(false); });
    c.addEventListener('drop', (e) => {
      if (!isFiles(e)) return;
      e.preventDefault();
      mark(false);
      const files = [...e.dataTransfer.files];
      if (!files.length) return;
      if (d.mode === 'mp') addFileFields(d, ui, files);
      else fileAsBody(d, ui, files[0]);
    });
    drawBody(d, ui);
    return c;
  }
  function pickFiles(multiple, onPick) {
    const i = h('input');
    i.type = 'file';
    i.multiple = multiple;
    i.addEventListener('change', () => { if (i.files && i.files.length) onPick([...i.files]); });
    i.click();
  }
  async function readFile(file, used) {
    if (file.size + (used || 0) > MAX_FILE) { toast(t('fileTooBig', { n: fmtSize(MAX_FILE) }), true); return null; }
    try { return new Uint8Array(await file.arrayBuffer()); } catch { toast(t('fileReadErr'), true); return null; }
  }
  // The Content-Type goes with the kind of the body until the user writes one: d.ctAuto is the value
  // this page put there, or the request came with (d.ctCame, and the kind it was for); CT_OFF, that
  // the page took it away.
  const CT_OFF = '\u0000';
  function ctCameWith(d) {
    const x = ctHeader(d);
    // Without a body it is there for a reason of its own.
    d.ctAuto = x && d.mode !== 'none' ? x.value : '';
    d.ctCame = x ? { mode: d.mode, value: x.value } : null;
  }
  // built: the text is what a multipart form was built to.
  function ctFollow(d, m, built) {
    const x = ctHeader(d), came = d.ctCame;
    if (x ? x.value !== d.ctAuto : d.ctAuto !== CT_OFF) return;
    // The same body, only edited as text.
    if (m === 'text' && x && (built || (d.text && came && x.value === came.value))) return;
    const v = came && came.mode === m ? came.value : CT_FOR[m];
    if (x && v) x.value = v;
    else if (x) d.headers.splice(d.headers.indexOf(x), 1);
    else if (v) d.headers.push({ on: true, name: 'Content-Type', value: v });
    d.ctAuto = v || CT_OFF;
  }
  const uiOf = (d, ui) => (ui && cmp.ui === ui && ui.d === d ? ui : null);
  // Content-Type from the file when the request has none, or has the one an earlier file set
  // (one typed by hand stays), shown in the headers.
  function ctFromFile(d, ui, type) {
    const v = safeCt(type) || 'application/octet-stream';
    const x = ctHeader(d);
    // The multipart type the form set (its boundary) is not one typed by hand either.
    const fromForm = !!x && /^\s*multipart\//i.test(x.value) && !!d.boundary && ctBoundary(x.value) === d.boundary;
    if (x && !fromForm && (!d.ctAuto || x.value !== d.ctAuto || (d.ctCame && x.value === d.ctCame.value))) return;
    if (x) x.value = v;
    else d.headers.push({ on: true, name: 'Content-Type', value: v });
    d.ctAuto = v;
    if (uiOf(d, ui)) { drawHeaders(d, ui); updateHdrNotes(d, ui); }
  }
  async function fileAsBody(d, ui, file) {
    const bytes = await readFile(file);
    if (!bytes) return;
    d.lost = 0;
    d.truncated = false;
    if (!bytes.length) { d.mode = 'none'; d.bin = null; d.binLen = 0; d.binName = ''; }
    else { d.mode = 'bin'; d.bin = bytesB64(bytes); d.binLen = bytes.length; d.binName = file.name; }
    ctFromFile(d, ui, file.type);
    changed(d);
    if (uiOf(d, ui)) { drawBody(d, ui); updateCtHint(d, ui); }
  }
  async function addFileFields(d, ui, files) {
    let used = d.mp.reduce((n, f) => n + (f.kind === 'file' ? f.bytes.length : 0), 0);
    let added = 0;
    for (const file of files) {
      const bytes = await readFile(file, used);
      if (!bytes) break;
      used += bytes.length;
      d.mp.push({ kind: 'file', name: 'file', filename: file.name, ct: safeCt(file.type) || 'application/octet-stream', bytes });
      added++;
    }
    if (!added) return;
    d.mpDirty = true;
    d.lost = 0;
    changed(d);
    if (uiOf(d, ui)) drawBody(d, ui);
  }
  // Switching to the form: fields from the text when it is multipart (the text may have been edited
  // since), and a Content-Type with the boundary (a Content-Type that is not multipart is replaced).
  function enterMp(d, ui) {
    // What leaving the form untouched brings back: the text and the Content-Type before it.
    const x0 = ctHeader(d);
    d.mpPrev = { text: d.text, crlf: d.crlf, ct: x0 ? x0.value : null, ctAuto: d.ctAuto, formCt: '' };
    d.mpDirty = false;
    if (d.text) {
      const f = mpFields(utf8Enc.encode(d.crlf ? d.text.replace(/\r?\n/g, '\r\n') : d.text), hdrVal(d, 'content-type'));
      if (f) d.mp = f;
    }
    mpPrepare(d, ui, true);
    const x1 = ctHeader(d);
    if (x1) d.mpPrev.formCt = x1.value;
  }
  // The boundary the body is built with: the one in a multipart Content-Type, a new one when it
  // occurs in a value. A request without a Content-Type gets one. force: replace one that is not
  // multipart.
  function mpPrepare(d, ui, force) {
    const x = ctHeader(d);
    const isMp = !!x && /^\s*multipart\//i.test(x.value);
    let b = isMp ? ctBoundary(x.value) : '';
    if (!BOUNDARY_RE.test(b)) b = BOUNDARY_RE.test(d.boundary) ? d.boundary : mpBoundary();
    while (mpClash(d.mp, b)) b = mpBoundary();
    d.boundary = b;
    let v = null;
    if (!x) d.headers.push({ on: true, name: 'Content-Type', value: d.ctAuto = 'multipart/form-data; boundary=' + b });
    else if (isMp) v = withBoundary(x.value, b);
    else if (force) v = 'multipart/form-data; boundary=' + b;
    if (x && v != null && v !== x.value) {
      if (d.mpPrev && d.mpPrev.formCt === x.value) d.mpPrev.formCt = v;
      if (!isMp || d.ctAuto === x.value) d.ctAuto = v;
      x.value = v;
    } else if (x) return;
    if (uiOf(d, ui)) { drawHeaders(d, ui); updateHdrNotes(d, ui); updateCtHint(d, ui); }
    saveSoon();
  }
  // Leaving the form: when it has fields the user changed and builds to text, the text becomes the
  // built body. Otherwise the text and the Content-Type from before the form come back (the
  // Content-Type only while it is still the one the form set); the fields stay for coming back.
  // True when the text is the built body.
  function mpToText(d) {
    const prev = d.mpPrev;
    d.mpPrev = null;
    const dirty = d.mpDirty;
    d.mpDirty = false;
    d.lost = 0;
    const bytes = d.mp.length && (dirty || !prev) ? buildMultipart(d.mp, d.boundary || mpBoundary()) : null;
    const s = bytes && bytes.length <= TEXT_FILE ? editableText(bytes) : null;
    if (s != null) {
      d.crlf = s.includes('\r\n');
      d.text = d.crlf ? s.replace(/\r\n/g, '\n') : s;
      return true;
    }
    if (!prev) { d.crlf = false; d.text = ''; return false; }
    d.text = prev.text;
    d.crlf = prev.crlf;
    const x = ctHeader(d);
    if (x && prev.formCt && x.value === prev.formCt) {
      if (prev.ct == null) d.headers.splice(d.headers.indexOf(x), 1);
      else x.value = prev.ct;
      d.ctAuto = prev.ctAuto;
    }
    return false;
  }
  function mpTable(d, ui, hold) {
    const tb = h('table', 'etable');
    const body = h('tbody');
    tb.append(body);
    const write = (redraw) => { d.mpDirty = true; changed(d); if (redraw) drawBody(d, ui); };
    d.mp.forEach((f, i) => {
      const tr = h('tr');
      const k = cellInput(f.name, t('hName'), (v) => { f.name = v; write(false); });
      let v;
      if (f.kind === 'text') v = cellInput(f.value, t('hValue'), (x) => { f.value = x; write(false); });
      else {
        v = h('div', 'bin-box');
        v.style.padding = '0 4px';
        v.style.gap = '4px 10px';
        const name = h('span', f.filename ? 't' : 'muted', f.filename ? vis(f.filename) : t('noFileName'));
        if (f.filename) name.style.unicodeBidi = 'isolate';
        const meta = [fmtSize(f.bytes.length), vis(safeCt(f.ct) || 'application/octet-stream')].join(' · ');
        v.append(name, h('span', 'body-meta', meta), h('span', 'grow'), btn(t('replaceFile'), 'sm', () => pickFiles(false, async (files) => {
          const used = d.mp.reduce((n, x) => n + (x.kind === 'file' && x !== f ? x.bytes.length : 0), 0);
          const bytes = await readFile(files[0], used);
          if (!bytes) return;
          f.bytes = bytes;
          f.filename = files[0].name;
          f.ct = safeCt(files[0].type) || 'application/octet-stream';
          write(uiOf(d, ui) != null);
        })));
      }
      tr.append(td('c-k', k), td('c-v', v), td('c-del', delBtn(() => { d.mp.splice(i, 1); write(true); })));
      body.append(tr);
    });
    hold.append(tb);
  }

  function drawMp(d, ui, content) {
    const hold = h('div');
    if (d.mp.length) mpTable(d, ui, hold);
    else hold.append(noneBox(t('mpEmpty')));
    const foot = h('div', 'card-f');
    foot.append(
      btn(t('addTextField'), 'sm ghost', () => { d.mpDirty = true; d.mp.push({ kind: 'text', name: '', value: '', ct: '' }); changed(d); drawBody(d, ui); focusLast(ui.bHold); }, 'plus'),
      btn(t('addFileField'), 'sm ghost', () => pickFiles(true, (files) => addFileFields(d, ui, files)), 'plus'));
    foot.style.flexWrap = 'wrap';
    content.push(hold, foot, h('div', 'ehint', t('mpAuto')));
  }
  function pickBtn(d, ui) {
    const b = btn(t('pickFile'), 'sm', () => pickFiles(false, (files) => fileAsBody(d, ui, files[0])));
    b.title = t('pickFileTitle');
    return b;
  }
  function drawBody(d, ui) {
    clearTimeout(jsonTimer);
    ui.ta = ui.code = ui.jsonErr = null;
    const hd = ui.bHd;
    hd.replaceChildren(...(canSee(d) ? [bodySeg(d, ui)] : []));
    hd.hidden = false;
    if (canSee(d) && d.view === 'view') { ui.ctHint = null; drawSent(d, ui); return; }
    const content = [], notes = [];
    if (d.files) notes.push(h('div', 'ehint warn', t('coFiles')));
    if (d.truncated && d.mode !== 'none') notes.push(h('div', 'ehint warn', t('bodyTrunc')));
    if (d.lost) notes.push(h('div', 'ehint warn', t('lostBody', { n: num(d.lost) })));
    ui.ctHint = h('div', 'ehint warn');
    ui.ctHint.hidden = true;

    if (d.mode === 'bin') {
      hd.append(h('span', 'body-meta', fmtSize(d.binLen)));
      const box = h('div', 'bin-box');
      const label = d.binName ? t('fileBody', { f: vis(d.binName), n: num(d.binLen) }) : t('binBody', { n: num(d.binLen) });
      box.append(h('span', 't', label), h('span', 'muted', t('binSent')), h('span', 'grow'));
      // A text file (valid UTF-8, up to 1 MB) can go into the text editor.
      const s = d.binLen <= TEXT_FILE && d.bin ? editableText(b64bytes(d.bin)) : null;
      if (s != null) {
        box.append(btn(t('asText'), 'sm', () => {
          d.crlf = s.includes('\r\n');
          d.text = d.crlf ? s.replace(/\r\n/g, '\n') : s;
          d.mode = looksJson(d.text) ? 'json' : 'text';
          d.bin = null;
          d.binLen = 0;
          d.binName = '';
          changed(d);
          drawBody(d, ui);
          updateCtHint(d, ui);
        }, 'edit'));
      }
      box.append(pickBtn(d, ui), btn(t('dropBody'), 'sm', () => {
        d.mode = 'none';
        d.bin = null;
        d.binLen = 0;
        d.binName = '';
        d.truncated = false;
        ctFollow(d, 'none', false);
        drawHeaders(d, ui);
        changed(d);
        drawBody(d, ui);
      }));
      ui.bHold.replaceChildren(box, ...notes);
      return;
    }

    const seg = h('div', 'seg');
    for (const m of BODY_MODES) {
      const b = h('button', null, t('b_' + m));
      b.type = 'button';
      b.style.whiteSpace = 'nowrap';
      b.setAttribute('aria-pressed', String(d.mode === m));
      b.addEventListener('click', () => {
        if (d.mode === m) return;
        if (m === 'mp') enterMp(d, ui);
        else { ctFollow(d, m, d.mode === 'mp' && mpToText(d)); drawHeaders(d, ui); }
        d.mode = m;
        changed(d);
        drawBody(d, ui);
        updateCtHint(d, ui);
        if (ui.ta) ui.ta.focus();
      });
      seg.append(b);
    }
    hd.append(h('span', 'grow'));
    if (d.mode === 'json') hd.append(btn(t('formatJson'), 'sm', () => formatJson(d, ui)));
    if (d.mode !== 'mp') hd.append(pickBtn(d, ui));
    if (d.mode === 'text' || (d.crlf && d.mode !== 'none' && d.mode !== 'mp')) {
      const l = h('label', 'check');
      const i = h('input');
      i.type = 'checkbox';
      i.checked = d.crlf;
      i.addEventListener('change', () => { d.crlf = i.checked; changed(d); });
      l.append(i, h('span', null, t('crlf')));
      l.title = t('crlfTitle');
      hd.append(l);
    }
    hd.append(seg);

    if (d.mode === 'none') content.push(noneBox(t('noBody')));
    else if (d.mode === 'mp') drawMp(d, ui, content);
    else if (d.mode === 'form') {
      ui.fRows = parsePairs(d.text);
      const hold = h('div');
      const draw = () => {
        hold.replaceChildren();
        if (ui.fRows.length) {
          hold.append(pairsTable(ui.fRows, encForm, (redraw) => {
            d.text = joinPairs(ui.fRows);
            d.lost = 0;
            changed(d);
            if (redraw) draw();
          }));
        }
      };
      const foot = h('div', 'card-f');
      foot.append(btn(t('addField'), 'sm ghost', () => { ui.fRows.push({ rk: '', rv: '', eq: true }); draw(); focusLast(hold); }, 'plus'));
      draw();
      content.push(hold, foot);
    } else {
      const ta = h('textarea', 'body-ta');
      ta.spellcheck = false;
      ta.autocomplete = 'off';
      ta.setAttribute('aria-label', t('body'));
      ta.value = d.text;
      ta.addEventListener('input', () => {
        d.text = ta.value;
        d.lost = 0;
        flagCtrl(ta, true);
        changed(d);
        if (d.mode === 'json') { clearTimeout(jsonTimer); jsonTimer = setTimeout(() => checkJson(d, ui), 250); }
      });
      flagCtrl(ta, true);
      ui.ta = ta;
      ui.code = codeEdit(ta, (s) => {
        const ct = hdrVal(d, 'content-type');
        return [d.mode === 'json' ? 'json' : editLang(ct, s), ct];
      });
      content.push(ui.code.el);
      if (d.mode === 'json') {
        const err = h('div', 'json-err');
        err.hidden = true;
        err._pos = -1;
        err.addEventListener('click', () => {
          if (err._pos < 0) return;
          ta.focus();
          ta.setSelectionRange(err._pos, Math.min(err._pos + 1, ta.value.length));
          if (ui.code) ui.code.reveal(err._pos);
        });
        ui.jsonErr = err;
        content.push(err);
      }
    }
    ui.bHold.replaceChildren(...content, ui.ctHint, ...notes);
    if (d.mode === 'json') checkJson(d, ui);
  }
  function updateCtHint(d, ui) {
    const el = ui.ctHint;
    if (!el) return;
    const want = CT_FOR[d.mode];
    const show = !!want && hdrVal(d, 'content-type') == null;
    el.hidden = !show;
    if (!show) return;
    el.replaceChildren(h('span', null, t('noCt')), btn(t('addCt', { v: want }), 'sm', () => {
      d.headers.push({ on: true, name: 'Content-Type', value: d.ctAuto = want });
      drawHeaders(d, ui);
      headersChanged(d, ui);
    }, 'plus'));
  }
  function checkJson(d, ui) {
    const err = ui.jsonErr, ta = ui.ta;
    if (!err || !ta || cmp.ui !== ui) return;
    let msg = '', pos = -1;
    if (d.text.trim()) {
      try { JSON.parse(d.text); } catch (e) {
        msg = String((e && e.message) || e);
        const m = /position (\d+)/.exec(msg);
        if (m) pos = Number(m[1]);
      }
    }
    err.hidden = !msg;
    err._pos = pos;
    err.textContent = msg ? t('jsonError', { e: vis(msg) }) + (pos >= 0 ? t('jsonJump') : '') : '';
    ta.classList.toggle('bad', !!msg);
  }
  function formatJson(d, ui) {
    try { JSON.parse(d.text); } catch { checkJson(d, ui); return; }
    // The token printer keeps number literals as written (JSON.stringify would round big ones).
    d.text = prettyJson(d.text, false);
    if (ui.ta) { ui.ta.value = d.text; flagCtrl(ui.ta, true); ui.code.paint(); }
    checkJson(d, ui);
    changed(d);
  }

  // ----- Sending -----

  function setStatus(d, kind, text, id) {
    d.st = kind ? { kind, text, id } : null;
    drawStatus(d);
  }
  function drawStatus(d) {
    const ui = cmp.ui;
    if (!ui || ui.d !== d) return;
    ui.send.disabled = d.busy;
    const s = d.st;
    ui.status.className = 'send-status' + (s && s.kind !== 'busy' ? ' ' + s.kind : '');
    ui.status.replaceChildren();
    if (!s) return;
    ui.status.append(h('span', null, s.text));
  }
  function validateDraft(d) {
    if (!/^[A-Z]+$/.test(draftMethod(d))) return ['method', t('badMethod')];
    const u = d.url.trim();
    // The variables of a collection are put in on the phone.
    if (collOf(d)) { if (/\{\{[^{}]+\}\}/.test(u)) return null; }
    else if (!d.held && /^(?:https?:\/\/)?[^/?#]*\{\{[^{}]+\}\}/i.test(u)) return ['url', t('varsNeedColl')];
    if (!/^https?:\/\/[^/?#\s]+/i.test(u)) return ['url', t('badUrl')];
    if (/[\s\u0000-\u001f\u007f-\u009f\u200b-\u200f\u2028\u2029\u202a-\u202e\u2060-\u2064\u2066-\u2069\ufeff]/.test(u)) return ['url', t('badUrlSpace')];
    // A held request keeps its host, whatever it is.
    if (d.held) return null;
    const to = draftUrl(d);
    try { new URL(to); } catch { return ['url', t('badHost')]; }
    // A browser takes more in a host than the phone does.
    if (/[^\w.~!$&'()*+,;=:[\]-]/.test(/^https?:\/\/(?:[^/?#]*@)?([^/?#]*)/.exec(to)[1])) return ['url', t('badHost')];
    return null;
  }
  // The scheme in lower case; a host outside ASCII in punycode; after the host, the characters an
  // address cannot have percent-encoded as UTF-8, as a browser does (the phone refuses them).
  function draftUrl(d) {
    let u = d.url.trim().replace(/^https?:/i, (x) => x.toLowerCase());
    const m = /^(https?:\/\/)([^/?#]*@)?([^/?#]*)/.exec(u);
    if (!m) return u;
    const enc = (s) => s.replace(/[^\x00-\x7f]+|["<>`]/g, encodeURIComponent);
    let host = m[3];
    if (/[^\x00-\x7f]/.test(host)) try { host = new URL(m[1] + host).host; } catch { /* validateDraft says so */ }
    return m[1] + enc(m[2] || '') + host + enc(u.slice(m[0].length));
  }
  // The flow a draft was made from, while the phone still has it (same id and start time): the
  // phone then files the new request under that flow's app.
  function draftFromId(d) {
    if (d.from == null || !d.fromKey) return null;
    const f = flowOf(d.from);
    return f && f._fk === d.fromKey ? d.from : null;
  }
  // The collection whose variables and authorization go with the request.
  const collOf = (d) => (d.coll ? { id: d.coll.id, item: d.coll.item } : d.into ? { id: d.into.id, item: coHasFirst(d.into) ? d.into.of : d.into.parent || undefined, auth: d.into.auth || undefined } : null);
  // A clone goes as the request it was made from (into.of) while the phone has that one.
  const coHasFirst = (into) => !!into.of && (!co.loaded || !!coFind(co.list.find((c) => c.id === into.id), into.of));
  function draftPayload(d) {
    let body = '';
    if (d.mode === 'bin') body = d.bin || '';
    else if (d.mode === 'mp') body = bytesB64(buildMultipart(d.mp, d.boundary || mpBoundary()));
    else if (d.mode !== 'none' && d.text) body = bytesB64(utf8Enc.encode(d.crlf ? d.text.replace(/\r?\n/g, '\r\n') : d.text));
    const p = {
      method: draftMethod(d),
      url: draftUrl(d),
      headers: d.headers.filter((x) => x.on && x.name.trim()).map((x) => ({ name: x.name.trim(), value: x.value })),
      bodyBase64: body,
      http1Only: d.http1,
    };
    const fromId = draftFromId(d);
    if (fromId != null) p.fromId = fromId;
    return p;
  }
  // POSTs go as JSON from this page only: the server refuses anything else.
  async function postJson(path, json) {
    const res = await fetch(path, {
      method: 'POST', credentials: 'same-origin', cache: 'no-store',
      headers: authHeaders({ 'Content-Type': 'application/json' }), body: json,
    });
    if (res.status === 401) showLogin();
    return res;
  }
  // flowId: the flow the call was about (replay, compose). A 404 then means the flow is gone if
  // the phone no longer has it, and a route the phone does not know (an older version) if it does.
  async function errorOf(res, flowId) {
    let j = null;
    try { j = await res.json(); } catch { /* no JSON body */ }
    const e = j && typeof j.error === 'string' ? vis(j.error) : '';
    switch (res.status) {
      case 502: return t('sendFailed', { e: e || 'HTTP 502' });
      case 400: return t('sendBad');
      case 413: return t('sendTooBig');
      case 422: { const m = /^No value for: (.+)$/.exec(e); return m ? t('coNoValue', { v: m[1] }) : coErr(e) || e || t('sendBad'); }
      case 403: return t('sendForbidden');
      case 405: case 501: return t('unavailable');
      // The collection of the request is gone: no fault of the app's version.
      case 404: return coErr(e) || (flowId == null ? t('unavailable') : (await flowExists(flowId)) ? t('unavailable') : t('gone'));
      default: return t('sendHttp', { n: res.status });
    }
  }
  async function flowExists(id) {
    try { await api('/api/flows/' + encodeURIComponent(id)); return true; } catch (e) { return !(e instanceof HttpError && e.status === 404); }
  }
  async function sentId(res) {
    if (!res.ok) return null;
    try { const j = await res.json(); return j && validId(j.id) ? j.id : null; } catch { return null; }
  }

  async function sendDraft(d) {
    // A held draft is decided on, never sent as a new request (heldToCompose makes it one).
    if (d.busy || d.held || d.wait || d.ro || d.failed) return;
    const bad = validateDraft(d);
    const ui = cmp.ui && cmp.ui.d === d ? cmp.ui : null;
    if (bad) {
      setStatus(d, 'bad', bad[1]);
      if (ui) {
        const el = bad[0] === 'url' ? ui.url : ui.custom.hidden ? ui.sel : ui.custom;
        (bad[0] === 'url' ? ui.box : el).classList.add('invalid');
        el.focus();
      }
      return;
    }
    const of = collOf(d);
    // The Content-Type boundary and the one the form is built with agree before it goes.
    if (d.mode === 'mp') mpPrepare(d, cmp.ui && cmp.ui.d === d ? cmp.ui : null, false);
    const p = draftPayload(d);
    if (of) p.collection = of;
    const json = JSON.stringify(p), sig = draftSig(d);
    if (json.length > MAX_POST) { setStatus(d, 'bad', t('sendTooBig')); return; }
    d.busy = true;
    d.preview = false;
    setStatus(d, 'busy', t('sending'));
    renderDraftTabs();
    try {
      const res = await postJson('/api/send', json);
      if (res.status === 401) { setStatus(d, null); return; }
      const id = await sentId(res);
      if (id != null) {
        setStatus(d, 'ok', t('sentAs', { n: id }), id);
        revealSent(id, d, sig);
      } else setStatus(d, 'bad', res.ok ? t('sendHttp', { n: res.status }) : await errorOf(res, null));
    } catch {
      setStatus(d, 'bad', t('noConn'));
    } finally {
      d.busy = false;
      drawStatus(d);
      renderDraftTabs();
    }
  }

  // The captured request as it was, byte for byte: its answer comes into the same tab.
  // A replay can take minutes (the exchange runs on the phone before the reply): until it is back
  // the flow cannot be replayed again, whatever is re-rendered meanwhile.
  async function replayFlow(id) {
    const key = flowKey(id);
    if (replaying.has(key)) return;
    replaying.add(key);
    const d = cmp.drafts.find((x) => x.flowId === id && x.open);
    if (d) { pinTab(d); setStatus(d, 'busy', t('replaying')); }
    const gen = authGen;
    try {
      const res = await postJson(`/api/flows/${encodeURIComponent(id)}/replay`, '{}');
      if (gen !== authGen || res.status === 401) return;
      const nid = await sentId(res);
      if (nid != null) {
        toast(t('sentAs', { n: nid }));
        if (d) { setStatus(d, 'ok', t('sentAs', { n: nid }), nid); revealSent(nid, d); }
      } else toast(res.ok ? t('sendHttp', { n: res.status }) : await errorOf(res, id), true);
    } catch {
      if (gen === authGen) toast(t('noConn'), true);
    } finally {
      replaying.delete(key);
      if (gen === authGen && d && d.st && d.st.kind === 'busy') setStatus(d, null);
    }
  }

  // The new flow reaches the list through /api/changes: once it is there, its answer comes into
  // the tab it was sent from.
  const reveal = new Map();
  // sig: draftSig of what was sent (none for a replay: it repeats what was sent before).
  function revealSent(id, d, sig) {
    reveal.set(id, { d, sig, until: Date.now() + 20000 });
    if (!tryReveal()) schedule(0);
  }
  function tryReveal() {
    let any = false;
    for (const [id, r] of reveal) {
      if (!st.byId.has(id)) { if (Date.now() > r.until) reveal.delete(id); continue; }
      reveal.delete(id);
      const d = r.d;
      // A later answer of the same tab is there already.
      if (!cmp.drafts.includes(d) || (d.sentId != null && d.sentId > id)) continue;
      any = true;
      d.sentId = d.flowId = id;
      if (r.sig) d.sentSig = r.sig;
      d.flowFk = flowKey(id);
      if (d.st && d.st.kind === 'ok') d.st = null;
      if (cmp.active === d.id) showAnswer(d);
      saveSoon();
    }
    return any;
  }
  // The answer changes, the request in the tab stays as it is (with the cursor in it).
  function showAnswer(d) {
    const ui = cmp.ui;
    det.tab = det.pref;
    st.openId = st.cursor = d.flowId;
    det.done = loadDetail(d.flowId);
    if (ui && ui.d === d) {
      if (ui.mock) ui.mock.hidden = false;
      // The body as it went belongs to the first answer only.
      if (d.view === 'view' && !canSee(d) && ui.bHold) { d.view = 'edit'; drawBody(d, ui); }
      drawStatus(d);
    }
    renderRows();
    const i = indexOfId(d.flowId);
    if (i >= 0 && !els.listPane.hidden) ensureVisible(i);
  }

  window.addEventListener('pagehide', () => { if (saveTimer) saveDrafts(); });

  // ---------- Intercept ----------
  //
  // Requests the phone holds until someone decides: forward, forward with changes, drop. The
  // rules live on the phone (shown here read only); the switch works from both. The page follows the held
  // list with a long poll (GET /api/intercept/wait), and that poll is also how the phone knows
  // someone is watching: nobody watching, nothing is held. The phone's clock rules the
  // countdowns: serverNowMs gives the offset to this computer's clock.

  const IC_AUTO = ['forward', 'synthetic', 'abort'];
  const IC_OUTCOMES = ['forwarded', 'modified', 'synthetic', 'aborted', 'autoForwarded', 'autoSynthetic', 'autoAborted',
    'clientGone', 'released', 'notHeld', 'repeatDropped'];
  const IC_BY = ['phone', 'web', 'timer', 'system'];
  const IC_REASONS = ['no_observer', 'queue_full', 'app_host_full', 'bytes_full', 'body_too_large', 'body_unbounded', 'body_slow', 'excluded'];
  const ic = {
    enabled: false, gen: null, offset: 0, held: [], rules: [], timeoutS: 8, auto: 'forward', quic: false,
    running: false, ctl: null, unavailable: false, seen: false, clock: 0, busy: new Set(), hushed: new Set(),
    // What the switch was just set to, until the phone answers.
    switching: null,
  };
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const icNow = () => Date.now() + ic.offset;
  const icLeft = (deadline) => Math.max(0, Math.ceil((deadline - icNow()) / 1000));
  const autoOf = (v) => (IC_AUTO.includes(v) ? v : 'forward');
  const notifyOk = () => window.isSecureContext && typeof Notification === 'function';
  const notifyOn = () => notifyOk() && Notification.permission === 'granted';
  // A hidden tab keeps watching only when it can tell about a held request: by a notification.
  const icWanted = () => st.authed && !ic.unavailable && (document.visibilityState === 'visible' || (ic.enabled && notifyOn()));
  const keyMod = (k) => `Ctrl+${k}`;
  const cap = (s) => (s ? s.charAt(0).toLocaleUpperCase(LOCALE) + s.slice(1) : s);

  function heldItem(x) {
    if (!x || typeof x !== 'object' || !Number.isSafeInteger(x.hid)) return null;
    return {
      hid: x.hid,
      flowId: Number.isSafeInteger(x.flowId) ? x.flowId : null,
      method: typeof x.method === 'string' ? x.method : '',
      url: typeof x.url === 'string' ? x.url : '',
      host: typeof x.host === 'string' ? x.host : '',
      app: x.app && typeof x.app === 'object' ? x.app : null,
      deadlineMs: Number.isFinite(x.deadlineMs) ? x.deadlineMs : 0,
      auto: autoOf(x.autoAction),
      createdMs: Number.isFinite(x.createdMs) ? x.createdMs : 0,
    };
  }
  function appLabel(a) { return a ? vis(String(a.label || a.package || 'uid ' + a.uid)) : t('noApp'); }
  // "https://host:port/path?q": the host part and the rest, for showing.
  function urlParts(url, host) {
    const m = /^[a-z][a-z0-9+.-]*:\/\/([^/?#]*)(.*)$/i.exec(url);
    return m ? { host: m[1], path: m[2] || '/' } : { host, path: url };
  }
  // Scheme, host and port as the phone compares them: the edit may change only the rest.
  function originOf(url) {
    const m = /^(https?):\/\/([^/?#]*)/i.exec(String(url).trim());
    if (!m) return '';
    const scheme = m[1].toLowerCase();
    let host = m[2].toLowerCase();
    if ((scheme === 'https' && host.endsWith(':443')) || (scheme === 'http' && host.endsWith(':80'))) host = host.replace(/:\d+$/, '');
    return scheme + '://' + host;
  }

  function outcomeText(o, n) {
    return IC_OUTCOMES.includes(o) ? t('o_' + o, { n: num(Number.isInteger(n) ? n : 502) }) : vis(o || '');
  }
  // What the page says about a held request that someone else decided.
  function decidedNote(by, outcome, status) {
    if (outcome === 'clientGone') return { state: 'gone', text: t('clientGone') };
    if (outcome === 'released') return { state: 'decided', text: t('decidedReleased') };
    const o = outcomeText(outcome, status);
    if (!o) return { state: 'ended', text: t('heldNoLonger') };
    // The timer's outcomes name it already: "forwarded by the timer".
    if (by === 'timer' || /^auto/.test(outcome)) return { state: 'decided', text: cap(o) + '.' };
    const key = { phone: 'decidedPhone', web: 'decidedWeb' }[by] || 'decidedSystem';
    return { state: 'decided', text: t(key, { o }) };
  }
  function traceText(tr) {
    if (tr.outcome === 'notHeld') {
      const r = IC_REASONS.includes(tr.reason) ? t('nh_' + tr.reason) : vis(tr.reason || '');
      return cap(r ? t('notHeldBecause', { r }) : t('o_notHeld'));
    }
    const parts = [outcomeText(tr.outcome, tr.syntheticStatus)];
    if (tr.outcome === 'repeatDropped' && validId(tr.repeatOf)) parts[0] += ` (#${tr.repeatOf})`;
    if (IC_BY.includes(tr.decidedBy) && !/^auto/.test(tr.outcome)) parts.push(t('by_' + tr.decidedBy));
    if (Number.isFinite(tr.heldMs) && tr.heldMs > 0) parts.push(t('heldFor', { d: fmtDur(tr.heldMs) }));
    return cap(parts.filter(Boolean).join(' · '));
  }
  // short: the seconds alone (the held rows), the auto action in the tooltip.
  function paintCountdown(el, x, short) {
    const s = icLeft(x.deadlineMs);
    const full = t('autoIn_' + autoOf(x.auto), { s: num(s) });
    const text = short ? t('secLeft', { s: num(s) }) : full;
    if (el.textContent !== text) { el.textContent = text; if (short) el.title = full; }
    el.classList.toggle('soon', s <= 3);
  }

  // ----- The held list -----

  function icApply(s) {
    if (!s || typeof s !== 'object') return;
    if (Number.isFinite(s.serverNowMs)) ic.offset = s.serverNowMs - Date.now();
    ic.enabled = !!s.enabled;
    ic.gen = Number.isSafeInteger(s.generation) ? s.generation : null;
    ic.timeoutS = Number.isFinite(s.timeoutS) ? s.timeoutS : 8;
    ic.auto = autoOf(s.autoAction);
    ic.quic = !!s.quicBlocked;
    ic.rules = Array.isArray(s.rules) ? s.rules.filter((r) => r && typeof r === 'object') : [];
    const held = (Array.isArray(s.held) ? s.held : []).map(heldItem).filter(Boolean);
    const before = new Set(ic.held.map((x) => x.hid));
    ic.held = held;
    if (ic.seen) for (const x of held) if (!before.has(x.hid)) icNotify(x);
    ic.seen = true;
    const byHid = new Map(held.map((x) => [x.hid, x]));
    for (const d of cmp.drafts) {
      if (!d.held || d.held.state !== 'held' || ic.busy.has(d.held.hid)) continue;
      const x = byHid.get(d.held.hid);
      if (x) d.held.deadlineMs = x.deadlineMs;
      else icEnded(d);
    }
    renderIc();
  }
  async function icLoop() {
    if (ic.running || !icWanted()) return;
    ic.running = true;
    const gen = authGen;
    let fails = 0;
    try {
      while (gen === authGen && icWanted()) {
        const ctl = ic.ctl = new AbortController();
        try {
          const q = ic.gen == null ? '' : '?since=' + encodeURIComponent(ic.gen);
          const s = await apiJson('/api/intercept/wait' + q, { signal: ctl.signal });
          if (gen !== authGen) return;
          fails = 0;
          icApply(s);
          if (ic.gen == null) await sleep(2000);
        } catch (e) {
          if (gen !== authGen || ctl.signal.aborted || is401(e)) return;
          // A phone without intercept (an older version): nothing to follow.
          if (e instanceof HttpError && (e.status === 404 || e.status === 405)) { ic.unavailable = true; return; }
          fails++;
          await sleep(Math.min(10000, 1000 * 2 ** Math.min(fails, 3)));
        }
      }
    } finally {
      if (gen === authGen) { ic.running = false; ic.ctl = null; }
    }
  }
  document.addEventListener('visibilitychange', () => {
    if (document.visibilityState === 'visible') icLoop();
    else if (!icWanted() && ic.ctl) ic.ctl.abort();
  });
  function icReset() {
    if (ic.ctl) ic.ctl.abort();
    clearInterval(ic.clock);
    Object.assign(ic, { enabled: false, gen: null, offset: 0, held: [], rules: [], running: false, ctl: null, unavailable: false, seen: false, clock: 0, switching: null });
    ic.busy.clear();
    ic.hushed.clear();
    els.heldList.replaceChildren();
    renderIc();
  }

  function icNotify(x) {
    if (document.visibilityState === 'visible' || !notifyOn()) return;
    try {
      const u = urlParts(x.url, x.host);
      const n = new Notification(t('notifHeld'), { body: vis(`${x.method} ${u.host}${u.path}`).slice(0, 200), tag: 'hs-held-' + x.hid });
      n.onclick = () => { window.focus(); n.close(); openHeld(x.hid); };
      setTimeout(() => n.close(), Math.max(1000, x.deadlineMs - icNow()));
    } catch { /* the browser refused */ }
  }
  els.heldNotify.addEventListener('click', async () => {
    if (!notifyOk()) return;
    let p = 'default';
    try { p = await Notification.requestPermission(); } catch { /* refused */ }
    if (p === 'granted') toast(t('notifyGranted'));
    else if (p === 'denied') toast(t('notifyDenied'), true);
    renderIc();
  });

  // The countdowns tick while something is held: in the list, the editor and the detail.
  function icClock() {
    const need = ic.held.length > 0 || cmp.drafts.some((d) => d.held && d.held.state === 'held');
    if (need && !ic.clock) ic.clock = setInterval(icTick, 250);
    else if (!need && ic.clock) { clearInterval(ic.clock); ic.clock = 0; }
  }
  function icTick() {
    if (document.visibilityState !== 'visible') return;
    for (const r of els.heldList.children) if (r._x) paintCountdown(r._p.c, r._x, true);
    if (els.hcard._x) paintCardClock(els.hcard._x);
    const ui = cmp.ui;
    if (ui && ui.hc && ui.d.held) paintCountdown(ui.hc, ui.d.held);
  }

  function renderIc() {
    const n = ic.held.length;
    els.heldN.hidden = !n;
    els.heldN.textContent = num(n);
    els.heldOn.hidden = !ic.enabled || n > 0;
    els.heldBar.hidden = !n;
    els.heldBarT.textContent = plural('icInd', n);
    els.held.setAttribute('aria-label', t('heldHead'));
    els.heldT.textContent = n ? `${t('icSwitch')} · ${num(n)}` : t('icSwitch');
    els.heldSw.checked = ic.switching ?? ic.enabled;
    els.heldSw.disabled = !ic.seen || ic.switching != null;
    els.heldMore.hidden = !n;
    els.heldAll.hidden = n < 2; // one has its own button
    els.heldEmpty.hidden = n > 0;
    els.heldEmpty.replaceChildren(h('div', 't', t(ic.enabled ? 'heldNone' : 'heldOff')),
      !ic.enabled ? '' : ic.rules.some((r) => r.enabled !== false && r.action !== 'skip')
        ? h('div', null, t('icTimer', { s: num(ic.timeoutS), a: t('auto_' + ic.auto) }))
        : h('div', null, `${t('rulesNone')} ${t('icReadOnly')}`));
    els.heldKeys.textContent = t('heldHint');
    els.heldNotify.hidden = !(n && notifyOk() && Notification.permission === 'default');
    els.heldNotify.title = t('notifyTitle');
    els.heldRules.title = t('rulesTitle');
    els.heldAll.title = t('forwardAllTitle');
    renderHeldRows();
    renderHeldCard();
    document.title = n ? `(${num(n)}) HttpSapsan` : 'HttpSapsan';
    for (const d of cmp.drafts) if (d.held) paintHeld(d);
    icClock();
  }
  function renderHeldRows() {
    const list = els.heldList;
    const rows = Array.from(list.children);
    while (rows.length < ic.held.length) { const r = heldRow(); rows.push(r); list.append(r); }
    while (rows.length > ic.held.length) rows.pop().remove();
    ic.held.forEach((x, i) => fillHeldRow(rows[i], x));
  }
  // The card over the page: the held request that runs out first, with its decisions. Not for one
  // already open in the editor, and not for one closed with the cross (a new request brings the
  // card back).
  function renderHeldCard() {
    const card = els.hcard;
    for (const hid of ic.hushed) if (!ic.held.some((x) => x.hid === hid)) ic.hushed.delete(hid);
    // Under a finding the editor is not seen: then its request is in the card as well.
    const a = info ? null : activeDraft();
    const x = ic.held
      .filter((y) => !ic.hushed.has(y.hid) && !(a && a.held && a.held.hid === y.hid))
      .reduce((m, y) => (m && m.deadlineMs <= y.deadlineMs ? m : y), null);
    const was = card._x;
    card._x = x;
    card.hidden = !x;
    if (!x) { els.hcardSay.textContent = ''; return; }
    if (!card._p) heldCardParts(card);
    const p = card._p, u = urlParts(x.url, x.host), m = x.method.toUpperCase();
    card.setAttribute('aria-label', t('notifHeld'));
    p.t.textContent = ic.held.length > 1 ? `${t('notifHeld')} · ${num(ic.held.length)}` : t('notifHeld');
    p.t.title = t('heldHead');
    p.x.title = t('close');
    p.x.setAttribute('aria-label', t('close'));
    p.m.textContent = vis(m).slice(0, 12);
    p.m.className = 'badge ' + methodCls(m);
    p.u.textContent = vis(u.path);
    p.u.title = vis(x.url);
    p.a.textContent = p.a.title = `${appLabel(x.app)} · ${vis(u.host)}`;
    p.fw.lastChild.textContent = t('heldForward');
    p.fw.title = t('heldForwardTitle');
    p.dr.lastChild.textContent = t('heldDrop');
    p.dr.title = t('heldDropTitle');
    p.ed.lastChild.textContent = t('modeEdit');
    p.ed.title = t('heldOpenTitle');
    if (!was || was.hid !== x.hid) {
      // Another request took the place under the pointer: a double click must not decide it too.
      card._at = Date.now();
      els.hcardSay.textContent = vis(`${t('notifHeld')}: ${m} ${u.host}${u.path}`).slice(0, 200);
    }
    for (const b of [p.fw, p.dr, p.ed]) b.disabled = ic.busy.has(x.hid);
    paintCardClock(x);
  }
  function heldCardParts(card) {
    const act = (fn) => () => { if (card._x && Date.now() - card._at > 400) fn(card._x.hid); };
    const p = card._p = { t: h('button', 'hcard-t'), c: h('span', 'hc'), m: h('span', 'badge'), u: h('span', 'hcard-u'), a: h('span', 'hcard-a'), bar: h('span') };
    p.t.type = 'button';
    p.t.addEventListener('click', () => setView('held'));
    p.x = btn('', 'sm icon', () => { for (const y of ic.held) ic.hushed.add(y.hid); renderHeldCard(); }, 'close');
    p.fw = btn(' ', 'primary', act((hid) => icDecide(hid, 'forward', {})));
    p.dr = btn(' ', 'deny', act((hid) => icDecide(hid, 'drop', {})));
    p.ed = btn(' ', '', act(openHeld));
    const head = h('div', 'hcard-h'), body = h('div', 'hcard-b'), foot = h('div', 'hcard-f'), bar = h('div', 'hcard-p');
    head.append(h('span', 'dot'), p.t, p.c, p.x);
    body.append(p.m, p.u, p.a);
    foot.append(p.fw, p.dr, p.ed);
    bar.append(p.bar);
    card.append(head, body, foot, bar);
  }
  function paintCardClock(x) {
    const p = els.hcard._p;
    paintCountdown(p.c, x);
    const all = x.createdMs ? x.deadlineMs - x.createdMs : ic.timeoutS * 1000;
    p.bar.style.transform = `scaleX(${Math.min(1, Math.max(0, (x.deadlineMs - icNow()) / Math.max(1, all)))})`;
  }
  function heldRow() {
    const r = h('div', 'hrow');
    r.tabIndex = 0;
    r.setAttribute('role', 'listitem');
    const p = { m: h('span', 'badge'), u: h('span', 'hu'), a: h('span', 'ha'), c: h('span', 'hc'), b: h('span', 'hb') };
    p.fw = btn(' ', 'sm primary', (e) => { e.stopPropagation(); icDecide(r._x.hid, 'forward', {}); }, 'send');
    p.dr = btn(' ', 'sm deny', (e) => { e.stopPropagation(); icDecide(r._x.hid, 'drop', {}); }, 'close');
    p.b.append(p.fw, p.dr);
    r.append(p.m, p.u, p.a, p.c, p.b);
    r.addEventListener('click', () => openHeld(r._x.hid));
    r.addEventListener('keydown', (e) => { if (e.key === 'Enter' && e.target === r) { e.preventDefault(); openHeld(r._x.hid); } });
    r._p = p;
    return r;
  }
  function fillHeldRow(r, x) {
    r._x = x;
    const p = r._p;
    p.m.textContent = vis(x.method.toUpperCase()).slice(0, 12);
    p.m.className = 'badge ' + methodCls(x.method.toUpperCase());
    const u = urlParts(x.url, x.host);
    p.u.replaceChildren(h('span', 'hh', vis(u.host)), document.createTextNode(vis(u.path)));
    p.u.title = vis(x.url);
    p.a.textContent = appLabel(x.app);
    p.a.title = x.app ? `${appLabel(x.app)}\n${vis(x.app.package || '')}` : '';
    paintCountdown(p.c, x, true);
    const busy = ic.busy.has(x.hid);
    r.classList.toggle('busy', busy);
    const a = info ? null : activeDraft();
    r.classList.toggle('open', !!a && !!a.held && a.held.hid === x.hid);
    p.fw.lastChild.textContent = t('heldForward');
    p.dr.lastChild.textContent = t('heldDrop');
    p.fw.setAttribute('aria-label', t('heldForward'));
    p.dr.setAttribute('aria-label', t('heldDrop'));
    p.fw.title = t('heldForwardTitle') + ` (${keyMod('F')})`;
    p.dr.title = t('heldDropTitle') + ` (${keyMod('D')})`;
    p.fw.disabled = p.dr.disabled = busy;
    r.title = t('heldOpenTitle');
  }

  // The rules, read only: they change on the phone.
  function rulesPop(anchor) {
    if (pop.anchor === anchor) { closePop(); return; }
    const list = (a, any) => (a && a.length ? a.map((s) => (s === '?' ? t('ruleUnknownApp') : vis(String(s)))).join(', ') : any);
    const items = [{ head: t('rulesHead') }];
    if (!ic.rules.length) items.push({ note: t('rulesNone') });
    for (const r of ic.rules) {
      const path = r.path && typeof r.path.pattern === 'string' ? vis(r.path.pattern) + (r.path.kind === 'prefix' ? '…' : '') : '';
      const main = [r.action === 'skip' ? t('ruleSkip') : t('ruleHold'), list(r.methods, t('ruleAnyMethod')), list(r.hosts, t('ruleAnyHost')), path]
        .filter(Boolean).join(' · ');
      const sub = [list(r.apps, t('ruleAnyApp')), r.httpsOnly ? t('ruleHttpsOnly') : '', r.enabled === false ? t('ruleOff') : ''].filter(Boolean).join(' · ');
      items.push({ note: main, sub, off: r.enabled === false });
    }
    items.push({ sep: true }, { note: t('icTimer', { s: num(ic.timeoutS), a: t('auto_' + ic.auto) }) },
      { note: ic.quic ? t('icQuic') : t('icNoQuic') }, { note: t('icReadOnly'), off: true });
    if (ic.held.length) items.push({ sep: true }, { label: t('forwardAll'), icon: 'send', onClick: icReleaseAll });
    const r = anchor.getBoundingClientRect();
    openPop(items, r.right - 340, r.bottom + 4, anchor);
  }
  els.heldRules.addEventListener('click', (e) => { e.stopPropagation(); rulesPop(els.heldRules); });
  els.heldAll.addEventListener('click', icReleaseAll);

  async function icReleaseAll() {
    const gen = authGen;
    // Busy while it goes: the long poll may tell first that they left, and their drafts are
    // then this page's to settle (heldLetGo), not someone else's.
    const gone = new Set(ic.held.map((x) => x.hid));
    for (const hid of gone) ic.busy.add(hid);
    const unbusy = () => { for (const hid of gone) ic.busy.delete(hid); };
    try {
      const res = await postJson('/api/intercept/release-all', '{}');
      unbusy();
      if (gen !== authGen || res.status === 401) return;
      if (!res.ok) { toast(t('sendHttp', { n: res.status }), true); renderIc(); return; }
      let j = {};
      try { j = await res.json(); } catch { /* no body */ }
      const n = j && Number.isSafeInteger(j.released) ? j.released : gone.size;
      ic.held = [];
      for (const d of cmp.drafts.slice()) {
        if (d.held && d.held.state === 'held' && gone.has(d.held.hid)) heldLetGo(d);
      }
      toast(t('releasedN', { n: num(n) }));
      renderIc();
    } catch {
      unbusy();
      if (gen === authGen) { toast(t('noConn'), true); renderIc(); }
    }
  }

  // The switch, the same one as on the phone. Off lets the held requests go unchanged; what
  // happened to them comes with the next answer of the long poll.
  els.heldSw.addEventListener('change', async () => {
    const on = els.heldSw.checked, gen = authGen;
    ic.switching = on;
    renderIc();
    let res = null;
    try { res = await postJson('/api/intercept/enabled', JSON.stringify({ enabled: on })); } catch { /* no connection */ }
    if (gen !== authGen) return;
    ic.switching = null;
    if (res && res.ok) ic.enabled = on;
    else if (!res || res.status !== 401) toast(res ? t('sendHttp', { n: res.status }) : t('noConn'), true);
    renderIc();
    if (document.activeElement === document.body) els.heldSw.focus();
  });

  // ----- Decisions -----

  // action: forward, drop, extend. d: the held draft the decision came from, if any.
  async function icDecide(hid, action, body, d) {
    if (ic.busy.has(hid)) return;
    const fromDraft = !!d;
    if (!d) d = cmp.drafts.find((x) => x.held && x.held.hid === hid && x.held.state === 'held') || null;
    ic.busy.add(hid);
    const gen = authGen;
    if (d) setStatus(d, 'busy', t('sending'));
    renderIc();
    let res = null, j = null;
    try {
      res = await postJson(`/api/intercept/${encodeURIComponent(hid)}/${action}`, JSON.stringify(body || {}));
      try { j = await res.json(); } catch { /* no JSON body */ }
    } catch { /* no connection */ }
    ic.busy.delete(hid);
    if (gen !== authGen || (res && res.status === 401)) return;
    j = j && typeof j === 'object' ? j : {};
    if (d) setStatus(d, null);
    const drop = () => { ic.held = ic.held.filter((x) => x.hid !== hid); };
    if (!res) {
      if (d) setStatus(d, 'bad', t('noConn')); else toast(t('noConn'), true);
    } else if (res.ok && action === 'extend') {
      if (Number.isFinite(j.deadlineMs)) {
        for (const x of ic.held) if (x.hid === hid) x.deadlineMs = j.deadlineMs;
        if (d) d.held.deadlineMs = j.deadlineMs;
      }
    } else if (res.ok) {
      drop();
      toast(cap(outcomeText(j.outcome)) || t('heldDone'));
      if (d && !fromDraft && heldDirty(d)) {
        // Decided from the list: the edits in the open draft stay, to send as a copy.
        heldLetGo(d, action === 'forward' ? t('heldSentUnchanged') : cap(outcomeText(j.outcome)) || t('heldDone'));
      } else if (d) {
        const fid = d.held.flowId;
        closeDraft(d.id);
        // Decided in the editor: the next held request comes up, as in Burp; with none left,
        // what became of this one. A decision from the list leaves the panes as they are.
        const next = ic.held.find((x) => !ic.busy.has(x.hid));
        if (fromDraft && next) openHeld(next.hid);
        else if (fromDraft && fid != null) openDetail(fid);
      }
    } else if (res.status === 409 || res.status === 410 || res.status === 404) {
      drop();
      const g = res.status === 404 ? { state: 'ended', text: t('heldNoLonger') }
        : res.status === 410 ? { state: 'gone', text: t('clientGone') } : decidedNote(j.decidedBy, j.outcome);
      if (d) { d.held.state = g.state; d.held.note = g.text; renderDraftTabs(); } else toast(g.text, true);
    } else {
      const e = typeof j.error === 'string' ? vis(j.error).slice(0, 300) : '';
      const msg = res.status === 422 ? t('heldInvalid', { e: e || 'HTTP 422' }) : res.status === 400 ? t('sendBad') : t('sendHttp', { n: res.status });
      if (d) setStatus(d, 'bad', msg); else toast(msg, true);
    }
    renderIc();
  }

  // A held request nobody here decided left the list: say who did, from the flow's trace.
  function icEnded(d) {
    d.held.state = 'ended';
    d.held.note = t('heldNoLonger');
    renderDraftTabs();
    icTrace(d);
  }
  async function icTrace(d) {
    const fid = d.held && d.held.flowId;
    if (fid == null) return;
    const gen = authGen;
    for (let i = 0; i < 4; i++) {
      try {
        const x = await apiJson('/api/flows/' + encodeURIComponent(fid));
        if (gen !== authGen || !d.held || d.held.state === 'held') return;
        const tr = x && x.intercept;
        if (tr && typeof tr === 'object' && tr.outcome) {
          const g = decidedNote(tr.decidedBy, tr.outcome, tr.syntheticStatus);
          d.held.state = g.state;
          d.held.note = g.text;
          paintHeld(d);
          renderDraftTabs();
          return;
        }
      } catch { return; }
      await sleep(500);
    }
  }

  // ----- The held draft -----
  //
  // A held request opens in the editor as a draft of its own kind: the decisions in place of
  // "Send", never kept in sessionStorage (it lives seconds, and its tokens with it).

  // The held bar takes the focus (not a button: a repeated Enter decides nothing), so the keys
  // work at once.
  function focusHeldBar() {
    const ui = cmp.ui;
    if (!ui || !ui.hbar || !ui.d || !ui.d.held) return;
    ui.hbar.tabIndex = -1;
    ui.hbar.focus({ preventScroll: true });
  }
  async function openHeld(hid) {
    const find = () => cmp.drafts.find((x) => x.held && x.held.hid === hid);
    if (find()) { showDraft(find().id); renderIc(); focusHeldBar(); return; }
    const gen = authGen;
    let c;
    try {
      c = await apiJson('/api/intercept/' + encodeURIComponent(hid));
    } catch (e) {
      if (gen !== authGen || is401(e)) return;
      if (e instanceof HttpError && e.status === 404) {
        ic.held = ic.held.filter((x) => x.hid !== hid);
        renderIc();
        toast(t('heldNoLonger'), true);
      } else toast(t('loadFailed', { e: e.message }), true);
      return;
    }
    if (gen !== authGen || !c || typeof c !== 'object') return;
    if (find()) { showDraft(find().id); focusHeldBar(); return; }
    if (Number.isFinite(c.serverNowMs)) ic.offset = c.serverNowMs - Date.now();
    const fid = validId(c.flowId) ? c.flowId : null;
    const d = makeDraft(c, { from: fid, fromKey: fid != null ? flowKey(fid) : '' });
    ctCameWith(d);
    d.held = {
      hid, flowId: fid, deadlineMs: Number.isFinite(c.deadlineMs) ? c.deadlineMs : 0, auto: autoOf(c.autoAction),
      state: 'held', note: '', origin: originOf(d.url), sig: '',
    };
    d.held.sig = heldSig(d);
    // The body as it came, and as the editor builds it untouched: an edit of the rest sends
    // these bytes, not the editor's rebuild (multipart, line ends).
    d.held.raw = typeof c.bodyBase64 === 'string' ? c.bodyBase64 : '';
    d.held.bodySig = draftPayload(d).bodyBase64;
    if (!addDraft(d)) return;
    renderIc();
    focusHeldBar();
  }
  // The held draft has edits that were not sent.
  function heldDirty(d) {
    return !!d.held && !!d.held.dirty && heldSig(d) !== d.held.sig;
  }
  // The request was decided from elsewhere (Forward all, the list's buttons): a draft with edits
  // stays open, marked, with "Send a copy"; one without closes.
  function heldLetGo(d, note) {
    if (!heldDirty(d)) { closeDraft(d.id); return; }
    d.held.state = 'decided';
    d.held.note = note || t('heldSentUnchanged');
    setStatus(d, null);
    paintHeld(d);
    renderDraftTabs();
  }
  function heldSig(d) {
    const p = draftPayload(d);
    return JSON.stringify([p.method, p.url, p.headers, p.bodyBase64]);
  }
  function heldForward(d, edited) {
    if (!d.held || d.held.state !== 'held') return;
    if (!edited) { icDecide(d.held.hid, 'forward', {}, d); return; }
    const ui = cmp.ui && cmp.ui.d === d ? cmp.ui : null;
    const bad = validateDraft(d) || (originOf(d.url) !== d.held.origin ? ['url', t('heldHostFixed')] : null);
    if (bad) {
      setStatus(d, 'bad', bad[1]);
      if (ui) {
        const el = bad[0] === 'url' ? ui.url : ui.custom.hidden ? ui.sel : ui.custom;
        (bad[0] === 'url' ? ui.box : el).classList.add('invalid');
        el.focus();
      }
      return;
    }
    if (d.mode === 'mp') mpPrepare(d, ui, false);
    const p = draftPayload(d);
    // Nothing changed: sent on as it came, byte for byte.
    const same = JSON.stringify([p.method, p.url, p.headers, p.bodyBase64]) === d.held.sig;
    // The body not edited: its original bytes go, whatever else changed.
    if (!same && p.bodyBase64 === d.held.bodySig) p.bodyBase64 = d.held.raw;
    const json = same ? '{}' : JSON.stringify(p);
    if (json.length > MAX_POST) { setStatus(d, 'bad', t('sendTooBig')); return; }
    icDecide(d.held.hid, 'forward', same ? {} : p, d);
  }
  function heldDrop(d, mode) {
    if (d.held && d.held.state === 'held') icDecide(d.held.hid, 'drop', mode === 'abort' ? { mode: 'abort' } : {}, d);
  }
  // Too late for the hold: what is in the editor goes as a new request from the phone.
  function heldToCompose(d) {
    if (!d.held || d.held.state === 'held') return;
    d.held = null;
    d.copy = d.edited = true;
    setStatus(d, null);
    renderWork();
    saveSoon();
    sendDraft(d);
  }

  function heldBar(d, ui) {
    ui.hbar = h('div', 'hbar');
    ui.hbar.setAttribute('role', 'group');
    ui.hbar.setAttribute('aria-label', t('heldTab'));
    paintHeld(d);
    return ui.hbar;
  }
  function paintHeld(d) {
    const ui = cmp.ui;
    if (!ui || ui.d !== d || !ui.hbar || !d.held) return;
    const H = d.held;
    const live = H.state === 'held';
    const focused = ui.hbar.contains(document.activeElement) ? document.activeElement.dataset.k : null;
    ui.hbar.className = 'hbar' + (live ? '' : ' ended');
    const acts = h('div', 'acts');
    const kids = [];
    if (live) {
      const busy = ic.busy.has(H.hid);
      ui.hc = h('span', 'hbar-c');
      paintCountdown(ui.hc, H);
      kids.push(h('span', 'hbar-t', t('heldTab')), ui.hc);
      const fw = btn(t('heldForward'), 'sm', () => heldForward(d, false), 'send');
      fw.title = `${t('heldForwardTitle')} (${keyMod('F')})`;
      const mod = btn(t('modForward'), 'sm', () => heldForward(d, true), 'edit');
      mod.title = `${t('modForwardTitle')} (${keyMod('Enter')})`;
      const split = h('div', 'split');
      const dr = btn(t('heldDrop'), 'sm deny', () => heldDrop(d, 'synthetic'));
      dr.title = `${t('heldDropTitle')} (${keyMod('D')})`;
      const more = btn('', 'sm icon deny split-arrow', (e) => {
        e.stopPropagation();
        if (pop.anchor === more) { closePop(); return; }
        const r = split.getBoundingClientRect();
        openPop([
          { label: t('drop502'), onClick: () => heldDrop(d, 'synthetic') },
          { label: t('dropAbort'), danger: true, onClick: () => heldDrop(d, 'abort') },
        ], r.left, r.bottom + 4, more);
      }, 'chev');
      more.title = `${t('drop502')} · ${t('dropAbort')}`;
      more.setAttribute('aria-label', more.title);
      more.setAttribute('aria-haspopup', 'menu');
      split.append(dr, more);
      const ext = btn(t('extend15'), 'sm ghost', () => icDecide(H.hid, 'extend', { seconds: 15 }, d));
      ext.title = t('extendTitle');
      for (const [b, k] of [[fw, 'fw'], [mod, 'mod'], [dr, 'dr'], [more, 'more'], [ext, 'ext']]) { b.disabled = busy; b.dataset.k = k; }
      acts.append(fw, mod, split, ext);
      kids.push(acts, h('div', 'hkeys', `${keyMod('F')} ${t('heldForward')} · ${keyMod('D')} ${t('heldDrop')} · ${keyMod('Enter')} ${t('modForward')}`));
      Object.assign(ui, { send: mod, hfw: fw, hmod: mod });
      paintPrimary(d);
    } else {
      ui.hc = null;
      kids.push(h('span', 'hbar-note', H.note || t('heldNoLonger')));
      const cp = btn(t('sendCopy'), 'sm primary', () => heldToCompose(d), 'send');
      cp.title = t('sendCopyTitle');
      cp.dataset.k = 'copy';
      acts.append(cp);
      kids.push(acts);
      Object.assign(ui, { send: cp, hfw: null, hmod: null });
    }
    ui.hbar.replaceChildren(...kids);
    if (focused) { const b = ui.hbar.querySelector(`[data-k="${focused}"]`); if (b && !b.disabled) b.focus(); }
  }
  // The likely decision stands out: "Forward" while nothing changed, "Edit and forward" after.
  function paintPrimary(d) {
    const ui = cmp.ui;
    if (!ui || ui.d !== d || !ui.hfw || !d.held) return;
    const edited = !!d.held.dirty && heldSig(d) !== d.held.sig;
    ui.hfw.classList.toggle('primary', !edited);
    ui.hmod.classList.toggle('primary', edited);
  }
  let heldSigTimer = 0;
  function heldEdited(d) {
    d.held.dirty = true;
    clearTimeout(heldSigTimer);
    heldSigTimer = setTimeout(() => paintPrimary(d), 250);
  }

  // ---------- Mocks and rewrites ----------
  //
  // Rules the phone applies to live traffic: answer instead of the server (mock), change the
  // response on its way back, change the request before it goes. They live on the phone and
  // are replaced as a whole (GET/PUT /api/mocks). The page edits a copy of one rule at a time
  // and saves it into a fresh copy of the set, so a change made on the phone meanwhile stays.
  // A body file goes up first (POST /api/mocks/file, written to disk as it arrives) and a rule
  // then names it by id; the phone deletes a file no rule names within an hour.

  const MK_ACTIONS = ['mock', 'rewriteResponse', 'rewriteRequest'];
  const MK_OPS = ['set', 'add', 'remove'];
  const MK_SKIP = ['body_too_large', 'body_slow', 'streaming', 'undecodable', 'file_missing', 'client_body', 'bad_url'];
  const MK_LIMITS = {
    maxRules: 200, inlineMaxBytes: 1048576, fileMaxBytes: 104857600, uploadMaxBytes: 104857600,
    filesTotalMaxBytes: 1073741824, findReplaceMaxBytes: 16777216, maxReplacements: 50, delayMaxMs: 60000, putMaxBytes: 50331648,
  };
  const mk = {
    loaded: false, enabled: true, active: false, rules: [], bypass: [], limits: Object.assign({}, MK_LIMITS),
    sel: null,      // the rule in the editor: its id, 0 for a new one, null for none
    draft: null, base: '', from: null, busy: false, up: null, timer: 0, msg: null, ui: null,
    rev: null,      // the phone's revision of the rules as last read (/api/status tells a newer one)
    statusTouched: false, // the status was typed, not the 200 a new mock starts with
    hostsText: null, pathText: null, // the host and path fields as typed (the rule has them normalized)
  };
  const enc8 = new TextEncoder();
  const mkBytes = (s) => enc8.encode(s || '').length;
  const mkList = (s, upper) => String(s || '').split(/[\s,]+/).map((x) => (upper ? x.toUpperCase() : x)).filter(Boolean);
  // A host pattern as the phone compares it, from what was typed or pasted from a browser: the
  // scheme, user, path, query and trailing dot go ("https://API.bank.com./v1" is "api.bank.com").
  // Null when it can never match a host. The same as the phone's editor.
  const mkPortOk = (p) => /^\d{1,5}$/.test(p) && Number(p) >= 1 && Number(p) <= 65535;
  function mkHostPattern(raw) {
    let s = String(raw).trim().toLowerCase();
    const scheme = /^[a-z][a-z0-9+.-]*:\/\//.exec(s);
    if (scheme) s = s.slice(scheme[0].length);
    const cut = s.search(/[/?#]/);
    if (cut >= 0) s = s.slice(0, cut);
    const at = s.lastIndexOf('@');
    if (at >= 0) s = s.slice(at + 1);
    if (!s) return null;
    const v6 = /^[0-9a-f:.*]+$/;
    if (s.startsWith('[')) {
      const end = s.indexOf(']');
      if (end < 0) return null;
      const host = s.slice(1, end), rest = s.slice(end + 1);
      if (!host || !v6.test(host)) return null;
      if (!rest) return '[' + host + ']';
      return rest.startsWith(':') && mkPortOk(rest.slice(1)) ? '[' + host + ']' + rest : null;
    }
    if ((s.match(/:/g) || []).length > 1) return v6.test(s) ? s : null;
    let host = s, port = null;
    const colon = s.indexOf(':');
    if (colon >= 0) {
      host = s.slice(0, colon);
      port = s.slice(colon + 1);
      if (!mkPortOk(port)) return null;
    }
    host = host.replace(/\.+$/, '');
    if (!host || !/^[a-z0-9*_.-]+$/.test(host) || host.includes('..')) return null;
    return port == null ? host : host + ':' + port;
  }
  function mkParseHosts(text) {
    const hosts = [], bad = [];
    for (const part of mkList(text)) {
      const x = mkHostPattern(part);
      if (x == null) bad.push(part);
      else if (!hosts.includes(x)) hosts.push(x);
    }
    return { hosts, bad };
  }
  // The path pattern as the phone compares it: from "/" ("v1/*" is "/v1/*"; a mask may start with
  // "*"). Null: "starts with" and a "*", which the phone takes literally (a mask is meant).
  function mkPathPattern(raw, kind) {
    const p = String(raw).trim();
    if (!p) return '';
    if (kind === 'prefix' && p.includes('*')) return null;
    if (p.startsWith('/') || (kind === 'glob' && p.startsWith('*'))) return p;
    return '/' + p;
  }
  function mkHostsError() {
    const bad = mkParseHosts(mk.hostsText != null ? mk.hostsText : (mk.draft ? mk.draft.hosts.join(', ') : '')).bad;
    return bad.length ? t('me_hostInvalid', { h: bad.map((x) => vis(x)).join(', ') }) : '';
  }
  function mkPathError() {
    const d = mk.draft;
    if (!d) return '';
    const kind = d.path ? d.path.kind : (mk.ui && mk.ui.pathKind) || 'prefix';
    const text = mk.pathText != null ? mk.pathText : (d.path ? d.path.pattern : '');
    return mkPathPattern(text, kind) == null ? t('me_pathStar') : '';
  }
  // The rule as the phone takes it back: without the counters and what it computed.
  function mkClean(r) {
    const o = Object.assign({}, r);
    delete o.hits; delete o.lastHitMs; delete o.bypassConflicts; delete o.shadowedBy;
    return o;
  }
  const mkSig = (r) => JSON.stringify(mkClean(Object.assign({}, r, { enabled: true })));
  const mkDirty = () => !!mk.draft && (mk.sel === 0 || mkSig(mk.draft) !== mk.base);
  const mkAction = (r) => (MK_ACTIONS.includes(r.action) ? r.action : 'mock');

  // The core's errors are in English: the known ones in the page's language.
  const MK_ERRORS = [
    [/^the name is longer than/i, 'me_name'],
    [/^the delay is longer than/i, 'me_delay'],
    [/^(?:invalid status|status must be from)/i, 'me_status'],
    [/^(.+) is not a header$/i, 'me_notHeader', 'h'],
    [/^invalid header name:? "?(.*?)"?$/i, 'me_headerName', 'h'],
    [/^(.+) cannot be changed: HttpSapsan sets it$/i, 'me_locked', 'h'],
    [/^the value of header (.+) has a line break or NUL$/i, 'me_headerValue', 'h'],
    [/^invalid value of header (.+)$/i, 'me_headerValue', 'h'],
    [/^invalid method "?(.*?)"?$/i, 'me_method', 'm'],
    [/^the new path must start/i, 'me_newPath'],
    [/^a query parameter has control/i, 'me_queryParam'],
    [/^an inline body is at most/i, 'me_inline'],
    [/^no body file chosen/i, 'me_noFile'],
    [/^(?:invalid body file id|the body file is missing)/i, 'me_fileMissing'],
    [/^the body file is larger than/i, 'me_fileBig'],
    [/^a mock answers with a whole body/i, 'me_frMock'],
    [/^find and replace needs 1 to (\d+) pairs/i, 'me_frPairs', 'n'],
    [/^a find text is empty/i, 'me_frEmpty'],
    [/^a find or replace text is longer than/i, 'me_replaceLong'],
    [/^inline bodies of all rules take [\d.]+ MB together, more than (\d+) MB/i, 'me_inlineTotal', 'n'],
    [/^invalid regular expression: ?(.*)$/i, 'me_regex', 'e'],
    [/^at most (\d+) rules/i, 'me_maxRules', 'n'],
    [/^not a JSON file/i, 'me_notJson'],
    [/^the flow has no response/i, 'ff_noResp'],
    [/^the response has not ended yet/i, 'ff_active'],
    [/^the response body was cut/i, 'ff_cut'],
    [/^the response body cannot be decoded/i, 'ff_undecodable'],
  ];
  function mkErr(e) {
    if (typeof e !== 'string' || !e) return '';
    const m = /^Rule (\d+): ([\s\S]*)$/.exec(e);
    const inner = m ? m[2] : e;
    let out = vis(inner);
    for (const [re, key, v] of MK_ERRORS) {
      const x = re.exec(inner);
      if (x) { out = t(key, v ? { [v]: vis(x[1]) } : undefined); break; }
    }
    return m ? t('mkErrRule', { n: m[1], e: out }) : cap(out);
  }

  // ----- On the phone -----

  function mkApply(j) {
    if (!j || typeof j !== 'object') return;
    mk.loaded = true;
    mk.enabled = j.enabled !== false;
    mk.active = !!j.active;
    mk.rules = (Array.isArray(j.rules) ? j.rules : []).filter((r) => r && typeof r === 'object' && Number.isSafeInteger(r.id) && r.id > 0);
    mk.bypass = (Array.isArray(j.bypassHosts) ? j.bypassHosts : []).filter((x) => typeof x === 'string');
    if (j.limits && typeof j.limits === 'object') for (const k of Object.keys(MK_LIMITS)) if (Number.isFinite(j.limits[k])) mk.limits[k] = j.limits[k];
    st.mocksActive = mk.active;
    if (j.revision != null) mk.rev = j.revision;
    renderMkInd();
  }
  async function mkLoad() {
    const gen = authGen;
    const j = await apiJson('/api/mocks');
    if (gen !== authGen) return false;
    mkApply(j);
    return true;
  }
  async function mkReply(res) {
    let j = null;
    try { j = await res.json(); } catch { /* no JSON body */ }
    return j;
  }
  function mkHttpErr(res, j) {
    if (j && typeof j.error === 'string') return mkErr(j.error);
    if (res.status === 413) return t('sendTooBig');
    if (res.status === 403) return t('sendForbidden');
    return unavailableOr(res, 'sendHttp');
  }
  // Read, change, write: fn changes a fresh copy of the set (false: nothing to do).
  async function mkMutate(fn) {
    if (mk.busy) return { ok: false };
    mk.busy = true;
    paintMkBusy();
    const gen = authGen;
    try {
      if (!(await mkLoad())) return { ok: false };
      const s = { enabled: mk.enabled, rules: mk.rules.map((r) => mkClean(JSON.parse(JSON.stringify(r)))) };
      if (fn(s) === false) return { ok: false };
      const res = await fetch('/api/mocks', {
        method: 'PUT', credentials: 'same-origin', cache: 'no-store',
        headers: authHeaders({ 'Content-Type': 'application/json' }), body: JSON.stringify(s),
      });
      if (gen !== authGen) return { ok: false };
      if (res.status === 401) { showLogin(); return { ok: false }; }
      const j = await mkReply(res);
      if (gen !== authGen) return { ok: false };
      if (!res.ok) return { ok: false, error: mkHttpErr(res, j) };
      mkApply(j);
      return { ok: true };
    } catch (e) {
      if (gen !== authGen || is401(e)) return { ok: false };
      return { ok: false, error: e instanceof HttpError ? unavailableOr({ status: e.status }, 'sendHttp') : t('noConn') };
    } finally {
      if (gen === authGen) { mk.busy = false; renderMkLight(); }
    }
  }

  // ----- The mark on the button -----

  function renderMkInd() {
    const n = mk.rules.filter((r) => r.enabled !== false).length;
    els.mkOnDot.hidden = !st.mocksActive;
    els.mkBtn.title = st.mocksActive ? (mk.loaded && n ? plural('mkInd', n) + '\n' : '') + t('mkIndTitle') : t('mkBtnTitle');
    els.mkBtn.setAttribute('aria-label', t('mkTitle'));
  }
  // From /api/status: the rules are fetched again when they turn on or change on the phone, for
  // the count in the header (the open panel reads them itself every 3 s).
  function mkStatus(active, rev) {
    const changed = rev != null && mk.rev != null && rev !== mk.rev;
    if (active === st.mocksActive && !changed) return;
    st.mocksActive = active;
    renderMkInd();
    if ((active || changed) && !els.mkDlg.open) mkLoad().catch(() => { /* the count waits for the next turn */ });
  }
  els.mkBtn.addEventListener('click', () => mkOpenPanel());

  // ----- The panel -----

  function mkSetMsg(text, bad) {
    mk.msg = text ? { text, bad: !!bad } : null;
    paintMkMsg();
  }
  function paintMkMsg() {
    const ui = mk.ui;
    if (!ui) return;
    ui.msg.textContent = mk.msg ? mk.msg.text : '';
    ui.msg.className = 'mk-msg' + (mk.msg ? (mk.msg.bad ? ' bad' : ' ok') : '');
  }
  function paintMkBusy() {
    const ui = mk.ui;
    if (!ui) return;
    els.mkDlg.classList.toggle('busy', mk.busy);
    if (ui.save) ui.save.disabled = mk.busy || !!mk.up || !mkDirty();
  }
  async function mkOpenPanel(draft) {
    if (draft && mkDirty() && !(await mkAskDiscard())) return;
    if (!els.mkDlg.open) {
      closePop();
      setMenu(false);
      mk.msg = null;
      els.mkDlg.showModal();
      // The menus and the toast must sit in the dialog (the top layer) to be seen over it.
      els.mkDlg.append(els.pop, els.toast);
      clearInterval(mk.timer);
      mk.timer = setInterval(mkPoll, 3000);
    }
    if (draft) mkEdit(0, draft);
    renderMk();
    try { await mkLoad(); } catch (e) {
      if (!is401(e)) mkSetMsg(e instanceof HttpError ? unavailableOr({ status: e.status }, 'sendHttp') : t('noConn'), true);
    }
    if (els.mkDlg.open) {
      // A rule deleted on the phone leaves the editor unless it has changes.
      if (mk.sel > 0 && !mk.rules.some((r) => r.id === mk.sel) && !mkDirty()) mkEdit(null);
      if (mk.sel == null && mk.rules.length) mkEdit(mk.rules[0].id);
      renderMk();
    }
  }
  async function mkPoll() {
    if (!els.mkDlg.open || mk.busy || document.visibilityState !== 'visible') return;
    try {
      if (!(await mkLoad())) return;
      const calm = mk.sel > 0 && !mk.up && !mkDirty() && !mkHostsError() && !mkPathError();
      // Deleted on the phone: an editor without changes goes to another rule, one with changes says so.
      if (mk.sel > 0 && !mk.up && !mk.rules.some((x) => x.id === mk.sel)) {
        if (calm) { mkEdit(mk.rules.length ? mk.rules[0].id : null); renderMk(); return; }
        if (!mk.msg) mkSetMsg(t('mkRuleGone'), true);
      }
      // An editor without changes shows the rule as it is now, unless someone is in one of its fields.
      const r = calm && !els.mkEd.contains(document.activeElement) ? mk.rules.find((x) => x.id === mk.sel) : null;
      if (r && mkSig(mkNorm(mkClean(r))) !== mk.base) { mkEdit(mk.sel); renderMk(); } else renderMkList();
    } catch { /* next turn */ }
  }
  async function mkClosePanel() {
    if (mkDirty() && !(await mkAskDiscard())) return;
    if (mk.up) { mk.up.xhr.abort(); mk.up = null; }
    clearInterval(mk.timer);
    mk.timer = 0;
    mkEdit(null);
    if (els.mkDlg.open) els.mkDlg.close();
  }
  function mkAskDiscard() {
    return confirmDlg(() => [t('mkDiscardTitle'), t('mkDiscardText'), t('mkDiscard')]);
  }
  els.mkDlg.addEventListener('close', () => {
    closePop();
    document.body.append(els.pop, els.toast);
    clearInterval(mk.timer);
    mk.timer = 0;
    mk.ui = null;
  });
  els.mkDlg.addEventListener('cancel', (e) => {
    e.preventDefault();
    if (!els.pop.hidden) { closePop(); return; }
    mkClosePanel();
  });
  // A file dropped outside the drop zone must not open in place of the page.
  for (const ev of ['dragover', 'drop']) els.mkDlg.addEventListener(ev, (e) => { if (e.dataTransfer && [...e.dataTransfer.types].includes('Files')) e.preventDefault(); });

  // The editor's copy of a rule; id 0 is a new one (draft: its fields).
  function mkEdit(id, draft) {
    if (mk.up) { mk.up.xhr.abort(); mk.up = null; }
    mk.msg = null;
    if (id == null) { mk.sel = null; mk.draft = null; mk.base = ''; return; }
    const src = id === 0 ? draft || mkBlank() : mk.rules.find((r) => r.id === id);
    if (!src) { mk.sel = null; mk.draft = null; return; }
    mk.sel = id;
    mk.draft = mkNorm(JSON.parse(JSON.stringify(mkClean(src))));
    if (id === 0) mk.draft.id = 0;
    // As on the phone: a mock starts with 200, which goes when the rule becomes a rewrite unless
    // it was typed.
    mk.statusTouched = mk.draft.action !== 'mock' || mk.draft.status !== 200;
    mk.hostsText = null;
    mk.pathText = null;
    mk.base = id === 0 ? '' : mkSig(mk.draft);
    mk.from = mkSent(mk.draft);
  }
  function mkBlank() {
    return {
      id: 0, enabled: true, name: '', action: 'mock', apps: [], hosts: [], methods: [], path: null, query: null, httpsOnly: false,
      status: 200, headers: [{ name: 'content-type', value: 'application/json' }], headerOps: [], method: null, newPath: null, queryOps: [],
      body: { kind: 'inline', inlineText: '', file: null, replacements: [] }, delayMs: 0,
    };
  }
  // Every field in the shape the editor expects, whatever came from the phone or an import.
  function mkNorm(r) {
    const arr = (v) => (Array.isArray(v) ? v.filter((x) => typeof x === 'string') : []);
    const pairs = (v) => (Array.isArray(v) ? v.filter((x) => x && typeof x === 'object').map((x) => ({ name: String(x.name ?? ''), value: String(x.value ?? '') })) : []);
    const ops = (v) => (Array.isArray(v) ? v.filter((x) => x && typeof x === 'object').map((x) => ({ op: MK_OPS.includes(x.op) ? x.op : 'set', name: String(x.name ?? ''), value: String(x.value ?? '') })) : []);
    const b = r.body && typeof r.body === 'object' ? r.body : {};
    const body = { kind: ['keep', 'inline', 'file', 'findReplace'].includes(b.kind) ? b.kind : 'keep', file: b.file && typeof b.file === 'object' ? b.file : null };
    if (typeof b.inlineBase64 === 'string' && b.inlineBase64) body.inlineBase64 = b.inlineBase64;
    else body.inlineText = typeof b.inlineText === 'string' ? b.inlineText : '';
    body.replacements = Array.isArray(b.replacements) ? b.replacements.filter((x) => x && typeof x === 'object')
      .map((x) => ({ find: String(x.find ?? ''), replace: String(x.replace ?? ''), regex: !!x.regex, ignoreCase: !!x.ignoreCase })) : [];
    return {
      id: Number.isSafeInteger(r.id) ? r.id : 0,
      enabled: r.enabled !== false,
      name: typeof r.name === 'string' ? r.name : '',
      action: mkAction(r),
      apps: arr(r.apps), hosts: arr(r.hosts), methods: arr(r.methods),
      path: r.path && typeof r.path === 'object' ? { kind: r.path.kind === 'glob' ? 'glob' : 'prefix', pattern: String(r.path.pattern ?? '') } : null,
      query: r.query && typeof r.query === 'object' ? { name: String(r.query.name ?? ''), value: r.query.value == null ? null : String(r.query.value) } : null,
      httpsOnly: !!r.httpsOnly,
      status: Number.isInteger(r.status) ? r.status : null,
      headers: pairs(r.headers), headerOps: ops(r.headerOps),
      method: typeof r.method === 'string' && r.method ? r.method : null,
      newPath: typeof r.newPath === 'string' && r.newPath ? r.newPath : null,
      queryOps: ops(r.queryOps), body,
      delayMs: Number.isFinite(r.delayMs) ? r.delayMs : 0,
    };
  }
  async function mkPick(id) {
    if (id === mk.sel) return;
    if (mkDirty() && !(await mkAskDiscard())) return;
    mkEdit(id);
    renderMk();
  }
  async function mkNew() {
    if (mkDirty() && !(await mkAskDiscard())) return;
    mkEdit(0);
    renderMk();
    const n = mk.ui && mk.ui.name;
    if (n) n.focus();
  }

  // What the editor can tell before the phone does.
  function mkCheck(d) {
    const a = d.action;
    const target = mkHostsError() || mkPathError();
    if (target) return target;
    if ([...d.name].length > 200) return t('me_name');
    if (!Number.isFinite(d.delayMs) || d.delayMs < 0 || d.delayMs > mk.limits.delayMaxMs) return t('me_delay');
    if (d.status != null && (!Number.isInteger(d.status) || d.status < 200 || d.status > 599)) return t('me_status');
    if (a === 'rewriteRequest') {
      if (d.method && !/^[A-Za-z0-9!#$%&'*+.^_`|~-]{1,32}$/.test(d.method.trim())) return t('me_method', { m: vis(d.method) });
      if (d.newPath && !/^\/[A-Za-z0-9\-._~!$&'()*+,;=:@\/%]*$/.test(d.newPath.trim())) return t('me_newPath');
    }
    const b = d.body;
    if (b.kind === 'inline' && b.inlineText != null && mkBytes(b.inlineText) > mk.limits.inlineMaxBytes) return t('me_inline');
    if (b.kind === 'file' && !(b.file && b.file.id)) return t('me_noFile');
    if (b.kind === 'findReplace') {
      if (a === 'mock') return t('me_frMock');
      if (!b.replacements.length || b.replacements.length > mk.limits.maxReplacements) return t('me_frPairs', { n: num(mk.limits.maxReplacements) });
      if (b.replacements.some((x) => !x.find)) return t('me_frEmpty');
    }
    return '';
  }
  // The rule as it goes to the phone. Only what the body kind uses: a text left from another kind
  // would be saved and sent with every listing for nothing.
  function mkSent(d) {
    const copy = mkClean(JSON.parse(JSON.stringify(d)));
    const cb = copy.body;
    if (cb.kind !== 'inline') { delete cb.inlineText; delete cb.inlineBase64; }
    if (cb.kind !== 'file') cb.file = null;
    if (cb.kind !== 'findReplace') cb.replacements = [];
    return copy;
  }
  async function mkSave() {
    const d = mk.draft;
    if (!d || mk.busy || mk.up) return;
    const bad = mkCheck(d);
    if (bad) { mkSetMsg(cap(bad), true); return; }
    const copy = mkSent(d), from = mk.from;
    let known = null, isNew = mk.sel === 0;
    const r = await mkMutate((s) => {
      known = new Set(s.rules.map((x) => x.id));
      const i = isNew ? -1 : s.rules.findIndex((x) => x.id === d.id);
      if (i < 0) {
        if (s.rules.length >= mk.limits.maxRules) return false;
        isNew = true;
        copy.id = 0;
        copy.enabled = true;
        s.rules.push(copy);
      } else {
        // The switch in the list saves at once; the editor keeps what the phone has. So do the
        // fields not changed here, which may have been changed on the phone meanwhile.
        copy.enabled = from.enabled = s.rules[i].enabled !== false;
        s.rules[i] = ruMerge(s.rules[i], from, copy);
      }
    });
    if (!r.ok) {
      if (r.error) mkSetMsg(r.error, true);
      else if (known && mk.rules.length >= mk.limits.maxRules) mkSetMsg(t('me_maxRules', { n: num(mk.limits.maxRules) }), true);
      return;
    }
    const saved = isNew ? mk.rules.find((x) => !known.has(x.id)) : mk.rules.find((x) => x.id === d.id);
    if (saved) mkEdit(saved.id);
    mkSetMsg(t('mkSaved'));
    renderMk();
  }
  function mkRevert() {
    if (mk.sel == null) return;
    if (mk.sel === 0) { mkEdit(mk.rules.length ? mk.rules[0].id : null); renderMk(); return; }
    mkEdit(mk.sel);
    renderMk();
  }
  function mkRuleLabel(r) {
    return r.name ? vis(r.name) : mkMatchText(r);
  }
  async function mkDelete() {
    const d = mk.draft;
    if (!d) return;
    if (mk.sel === 0) { mkEdit(mk.rules.length ? mk.rules[0].id : null); renderMk(); return; }
    const f = d.body && d.body.kind === 'file' && d.body.file ? d.body.file : null;
    const ok = await confirmDlg(() => [t('mkDelTitle'),
      t('mkDelText', { n: mkRuleLabel(d) }) + (f ? ' ' + t('mkDelFile', { f: vis(f.name || '') }) : ''), t('deleteOne')]);
    if (!ok) return;
    const id = d.id;
    const r = await mkMutate((s) => {
      const before = s.rules.length;
      s.rules = s.rules.filter((x) => x.id !== id);
      return s.rules.length !== before;
    });
    if (r.error) { mkSetMsg(r.error, true); return; }
    const next = mk.rules[0];
    mkEdit(next ? next.id : null);
    renderMk();
  }
  async function mkToggle(id, on) {
    const r = await mkMutate((s) => {
      const x = s.rules.find((y) => y.id === id);
      if (!x) return false;
      x.enabled = on;
    });
    if (r.error) mkSetMsg(r.error, true);
    if (r.ok && mk.draft && mk.draft.id === id) mk.draft.enabled = on;
    renderMkLight();
  }
  async function mkSwitch(on) {
    const r = await mkMutate((s) => { s.enabled = on; });
    if (r.error) mkSetMsg(r.error, true);
    renderMkLight();
  }
  async function mkMove(id, by) {
    const r = await mkMutate((s) => {
      const i = s.rules.findIndex((x) => x.id === id), j = i + by;
      if (i < 0 || j < 0 || j >= s.rules.length) return false;
      [s.rules[i], s.rules[j]] = [s.rules[j], s.rules[i]];
    });
    if (r.error) mkSetMsg(r.error, true);
    renderMkLight();
  }

  // ----- Export and import -----

  async function mkExport() {
    const gen = authGen;
    try {
      const blob = await (await api('/api/mocks/export')).blob();
      if (gen === authGen) saveBlob(blob, `httpsapsan-mocks-${stamp()}.json`);
    } catch (e) {
      if (gen === authGen && !is401(e)) mkSetMsg(e instanceof HttpError ? unavailableOr({ status: e.status }, 'sendHttp') : t('noConn'), true);
    }
  }
  function mkImport(replace) {
    pickFiles(false, async (files) => {
      const file = files[0];
      if (file.size > mk.limits.putMaxBytes) { mkSetMsg(t('mkImportBad', { e: t('sendTooBig') }), true); return; }
      let text;
      try { text = await file.text(); } catch { mkSetMsg(t('fileReadErr'), true); return; }
      if (replace && !(await confirmDlg(() => [t('mkReplaceTitle'), t('mkReplaceText'), t('mkReplaceOk')]))) return;
      const gen = authGen;
      mk.busy = true;
      paintMkBusy();
      try {
        const res = await postJson('/api/mocks/import?mode=' + (replace ? 'replace' : 'append'), text);
        if (gen !== authGen || res.status === 401) return;
        const j = await mkReply(res);
        if (!res.ok) { mkSetMsg(t('mkImportBad', { e: mkHttpErr(res, j) }), true); return; }
        mkApply(j);
        const missing = Array.isArray(j.missingFiles) ? j.missingFiles.filter(Number.isSafeInteger) : [];
        let m = t('mkImported', { n: num(Number.isSafeInteger(j.added) ? j.added : 0) });
        if (missing.length) m += ' ' + t('mkMissing', { ids: missing.map((x) => '#' + x).join(', ') });
        if (mk.sel > 0 && !mk.rules.some((x) => x.id === mk.sel) && !mkDirty()) mkEdit(null);
        if (mk.sel == null && mk.rules.length) mkEdit(mk.rules[0].id);
        mkSetMsg(m, missing.length > 0);
      } catch {
        if (gen === authGen) mkSetMsg(t('noConn'), true);
      } finally {
        if (gen === authGen) { mk.busy = false; renderMk(); }
      }
    });
  }
  function mkMoreMenu(anchor) {
    if (pop.anchor === anchor) { closePop(); return; }
    const r = anchor.getBoundingClientRect();
    openPop([
      { head: t('mkImport') },
      { label: t('mkImportAdd'), icon: 'plus', onClick: () => mkImport(false) },
      { label: t('mkImportReplace'), icon: 'replay', onClick: () => mkImport(true) },
      { sep: true },
      { label: t('mkExport'), icon: 'down', disabled: !mk.rules.length, onClick: mkExport },
    ], r.right - 330, r.bottom + 4, anchor);
  }

  // ----- Body files -----

  function mkUpload(file, fromText) {
    const d = mk.draft;
    if (!d || !file) return;
    const lim = mk.limits.uploadMaxBytes;
    if (file.size > lim) { mkSetMsg(t('mkFileTooBig', { n: fmtSize(lim) }), true); return; }
    if (mk.up) mk.up.xhr.abort();
    const gen = authGen;
    const xhr = new XMLHttpRequest();
    const name = String(file.name || 'body').slice(0, 200);
    let q = '?name=' + encodeURIComponent(name);
    if (file.type) q += '&mime=' + encodeURIComponent(file.type);
    xhr.open('POST', '/api/mocks/file' + q);
    xhr.setRequestHeader('Content-Type', 'application/octet-stream');
    xhr.setRequestHeader('X-HS-Token', sessionToken);
    xhr.responseType = 'json';
    const up = mk.up = { xhr, p: 0, name };
    const done = () => { if (mk.up === up) mk.up = null; };
    xhr.upload.onprogress = (e) => { if (e.lengthComputable && mk.up === up) { up.p = e.loaded / Math.max(1, e.total); paintMkUpload(); } };
    xhr.onload = () => {
      done();
      if (gen !== authGen || mk.draft !== d) return;
      if (xhr.status === 401) { showLogin(); return; }
      const j = xhr.response && typeof xhr.response === 'object' ? xhr.response : null;
      if (xhr.status === 201 && j && j.file && typeof j.file.id === 'string') {
        d.body.kind = 'file';
        // "Save as a file": the text is in the file now and does not stay in the rule too.
        if (fromText) { d.body.inlineText = ''; delete d.body.inlineBase64; }
        d.body.file = { id: j.file.id, name: String(j.file.name || name), mime: j.file.mime == null ? null : String(j.file.mime), size: Number(j.file.size) || 0 };
        mkSetMsg('');
      } else if (xhr.status === 413) mkSetMsg(t('mkFileTooBig', { n: fmtSize(lim) }), true);
      else if (xhr.status === 507) mkSetMsg(t('mkNoSpace', { n: fmtSize(mk.limits.filesTotalMaxBytes) }), true);
      else mkSetMsg(t('mkUploadFail', { e: j && typeof j.error === 'string' ? vis(j.error) : 'HTTP ' + xhr.status }), true);
      renderMkEditor();
    };
    xhr.onerror = () => { done(); if (gen === authGen && mk.draft === d) { mkSetMsg(t('mkUploadFail', { e: t('noConn') }), true); renderMkEditor(); } };
    xhr.onabort = done;
    xhr.send(file);
    renderMkEditor();
  }
  function paintMkUpload() {
    const ui = mk.ui;
    if (!ui || !ui.upT || !mk.up) return;
    ui.upT.textContent = t('mkUploading', { p: num(Math.floor(mk.up.p * 100)) });
    ui.upBar.style.width = (mk.up.p * 100).toFixed(1) + '%';
  }
  // A text body over the inline limit goes up as a file instead.
  function mkTextToFile() {
    const d = mk.draft;
    if (!d) return;
    const ct = (d.headers.find((x) => x.name.trim().toLowerCase() === 'content-type') || {}).value || 'text/plain';
    const ext = /json/i.test(ct) ? 'json' : /html/i.test(ct) ? 'html' : /xml/i.test(ct) ? 'xml' : 'txt';
    mkUpload(new File([d.body.inlineText || ''], 'body.' + ext, { type: ct.split(';')[0].trim() }), true);
  }

  // ----- Painting -----

  function mkMatchText(r) {
    const list = (a, any) => (a && a.length ? a.map((s) => (s === '?' ? t('ruleUnknownApp') : vis(String(s)))).join(', ') : any);
    const path = r.path && r.path.pattern ? vis(r.path.pattern) + (r.path.kind === 'prefix' ? '…' : '') : '';
    return [list(r.hosts, t('ruleAnyHost')), path, r.methods && r.methods.length ? list(r.methods, '') : ''].filter(Boolean).join(' · ');
  }
  function renderMk() {
    if (!renderMkLight()) return;
    renderMkEditor();
  }
  // Everything but the editor, which keeps its scroll and focus.
  function renderMkLight() {
    renderMkInd();
    if (!els.mkDlg.open) { mk.ui = null; return false; }
    els.mkTitle.textContent = t('mkTitle');
    els.mkOnL.textContent = t('mkEnabled');
    els.mkOn.checked = mk.enabled;
    els.mkOn.disabled = mk.busy;
    els.mkOnWrap.title = t('mkEnabledTitle');
    els.mkState.textContent = mk.active ? t('mkStateOn') : mk.enabled ? t('mkStateIdle') : t('mkStateOff');
    els.mkState.className = 'mk-state' + (mk.active ? ' on' : '');
    els.mkMore.title = `${t('mkImport')} · ${t('mkExport')}`;
    els.mkMore.setAttribute('aria-label', els.mkMore.title);
    els.mkX.title = t('close');
    els.mkX.setAttribute('aria-label', t('close'));
    els.mkNewL.textContent = t('mkNew');
    els.mkNewBtn.disabled = mk.rules.length >= mk.limits.maxRules;
    els.mkOrder.textContent = t('mkOrderHint');
    els.mkNote.textContent = t('mkNotHere');
    renderMkList();
    paintMkBusy();
    return true;
  }
  function renderMkList() {
    const list = els.mkList;
    const items = mk.rules.slice();
    const rows = [];
    for (const [i, r] of items.entries()) rows.push(mkRow(r, i, items.length));
    if (mk.sel === 0 && mk.draft) rows.push(mkRow(mk.draft, items.length, items.length, true));
    if (!rows.length) rows.push(h('div', 'mk-empty', t('mkEmpty')));
    list.replaceChildren(...rows);
  }
  function mkRow(r, i, n, isDraft) {
    const a = mkAction(r);
    const row = h('div', 'mk-row' + (mk.sel === (isDraft ? 0 : r.id) ? ' on' : '') + (r.enabled === false || !mk.enabled ? ' off' : ''));
    row.setAttribute('role', 'listitem');
    const cb = h('input');
    cb.type = 'checkbox';
    cb.checked = r.enabled !== false;
    cb.disabled = isDraft || mk.busy;
    cb.title = t('mkRuleOn');
    cb.setAttribute('aria-label', t('mkRuleOn'));
    cb.addEventListener('click', (e) => e.stopPropagation());
    cb.addEventListener('change', () => mkToggle(r.id, cb.checked));
    const main = h('button', 'mk-rmain');
    main.type = 'button';
    const l1 = h('span', 'mk-r1');
    l1.append(h('span', 'tag mk-a' + (a === 'mock' ? ' is-mock' : ''), t('actShort_' + a)));
    l1.append(h('span', 'mk-rn', isDraft ? (r.name ? vis(r.name) : t('mkNewRule')) : mkRuleLabel(r)));
    const l2 = h('span', 'mk-r2', r.name || isDraft ? mkMatchText(r) : (r.apps && r.apps.length ? r.apps.map((x) => vis(x)).join(', ') : ''));
    main.append(l1, l2);
    // The rule before it (or a mock) takes every request of this one: said in words, as the
    // checkbox alone looks like a rule at work.
    const by = !isDraft && mk.enabled && r.enabled !== false && r.shadowedBy != null ? mk.rules.find((x) => x.id === r.shadowedBy) : null;
    if (by) main.append(h('span', 'mk-r3', t(mkAction(by) === mkAction(r) ? 'mkShadowed' : 'mkShadowedMock', { r: mkRuleLabel(by) })));
    main.addEventListener('click', () => mkPick(isDraft ? 0 : r.id));
    const side = h('span', 'mk-rside');
    if (isDraft) side.append(h('span', 'mk-unsaved', t('mkUnsaved')));
    else {
      const conf = Array.isArray(r.bypassConflicts) ? r.bypassConflicts : [];
      if (conf.length) {
        const w = h('span', 'mk-warn', '!');
        w.title = t('mkBypass', { h: conf.map((x) => vis(x)).join(', ') });
        side.append(w);
      }
      const hits = Number.isSafeInteger(r.hits) ? r.hits : 0;
      const hn = h('span', 'mk-hits' + (hits ? '' : ' zero'), num(hits));
      hn.title = hits ? t('mkHitsTitle', { n: num(hits), t: Number.isFinite(r.lastHitMs) ? fmtDateTime(r.lastHitMs) : '-' }) : t('mkHitsNever');
      side.append(hn);
      const up = btn('', 'sm icon ghost mk-mv', () => mkMove(r.id, -1), 'up');
      const dn = btn('', 'sm icon ghost mk-mv', () => mkMove(r.id, 1), 'chev');
      up.title = t('mkUp'); up.setAttribute('aria-label', t('mkUp')); up.disabled = i === 0 || mk.busy;
      dn.title = t('mkDown'); dn.setAttribute('aria-label', t('mkDown')); dn.disabled = i >= n - 1 || mk.busy;
      side.append(up, dn);
    }
    row.append(cb, main, side);
    return row;
  }

  // The editor: rebuilt on a change of action or body kind; typing changes the draft in place.
  // painting: called by the editor's own rebuild, which keeps the message shown.
  function mkChanged(painting) {
    const ui = mk.ui;
    if (!ui) return;
    const dirty = mkDirty();
    if (ui.save) ui.save.disabled = mk.busy || !!mk.up || !dirty;
    if (ui.revert) ui.revert.hidden = !dirty || mk.sel === 0;
    if (mk.msg && !painting) mkSetMsg('');
    const row = els.mkList.querySelector('.mk-row.on .mk-rn');
    if (row && mk.draft) row.textContent = mk.draft.name ? vis(mk.draft.name) : mk.sel === 0 ? t('mkNewRule') : mkMatchText(mk.draft);
    if (ui.paintBypass) ui.paintBypass();
    if (ui.paintSize) ui.paintSize();
    if (ui.code) ui.code.paint();
  }
  function mkIn(value, ph, onInput, cls) {
    const e = h('input', 'input' + (cls ? ' ' + cls : ''));
    e.type = 'text';
    e.spellcheck = false;
    e.autocomplete = 'off';
    e.value = value == null ? '' : String(value);
    if (ph) e.placeholder = ph;
    flagCtrl(e);
    e.addEventListener('input', () => { flagCtrl(e); onInput(e.value); mkChanged(); });
    return e;
  }
  function mkFld(label, control, hint, cls) {
    const f = h('label', 'mk-f' + (cls ? ' ' + cls : ''));
    f.append(h('span', 'mk-l', label), control);
    if (hint) f.append(h('span', 'mk-hint', hint));
    return f;
  }
  function mkSec(title, sub) {
    const s = h('div', 'mk-sec');
    s.append(h('span', null, title));
    if (sub) s.append(h('span', 'mk-sub', sub));
    return s;
  }
  function mkSeg(values, cur, label, onPick) {
    const seg = h('div', 'seg mk-seg');
    seg.setAttribute('role', 'group');
    for (const [v, text] of values) {
      const b = h('button', null, text);
      b.type = 'button';
      b.setAttribute('aria-pressed', String(v === cur));
      b.addEventListener('click', () => { if (v !== cur) onPick(v); });
      seg.append(b);
    }
    return seg;
  }
  function mkSelect(values, cur, label, onPick) {
    const s = h('select', 'input');
    s.setAttribute('aria-label', label);
    for (const [v, text] of values) s.append(new Option(text, v));
    s.value = cur;
    s.addEventListener('change', () => { onPick(s.value); mkChanged(); });
    return s;
  }
  // A table of rows (headers, header and query changes, find and replace) with an add button.
  function mkTable(rows, cols, addLabel, blank, max) {
    const wrap = h('div', 'mk-tbl');
    const draw = () => {
      const kids = [];
      if (rows.length) {
        const tb = h('table', 'etable');
        const body = h('tbody');
        rows.forEach((x, i) => {
          const tr = h('tr');
          for (const c of cols) tr.append(td(c.cls, c.make(x, () => draw())));
          tr.append(td('c-del', delBtn(() => { rows.splice(i, 1); draw(); mkChanged(); })));
          body.append(tr);
        });
        tb.append(body);
        kids.push(tb);
      }
      const foot = h('div', 'card-f');
      const add = btn(addLabel, 'sm ghost', () => {
        rows.push(blank());
        draw();
        mkChanged();
        const i = wrap.querySelector('tr:last-child input[type="text"]');
        if (i) i.focus();
      }, 'plus');
      add.disabled = max != null && rows.length >= max;
      foot.append(add);
      kids.push(foot);
      wrap.replaceChildren(...kids);
    };
    draw();
    return wrap;
  }
  const mkOpCol = (x, redraw) => mkSelect(MK_OPS.map((o) => [o, t('op_' + o)]), x.op, t('mkOp'), (v) => { x.op = v; redraw(); });
  const mkOpsTable = (rows, addLabel, nameLabel) => mkTable(rows, [
    { cls: 'c-op', make: mkOpCol },
    { cls: 'c-k', make: (x) => mkIn(x.name, nameLabel, (v) => { x.name = v; }) },
    { cls: 'c-v', make: (x) => { const e = mkIn(x.value, t('hValue'), (v) => { x.value = v; }); e.disabled = x.op === 'remove'; return e; } },
  ], addLabel, () => ({ op: 'set', name: '', value: '' }));

  function renderMkEditor() {
    const box = els.mkEd;
    const d = mk.draft;
    const old = box.querySelector('.mk-scroll');
    const keep = old && box._sel === mk.sel ? old.scrollTop : 0;
    box._sel = mk.sel;
    mk.ui = { msg: h('div', 'mk-msg') };
    if (!d) {
      const e = h('div', 'det-empty');
      e.append(h('div', 't', mk.rules.length ? t('mkNoSel') : t('mkTitle')), h('div', null, mk.rules.length ? '' : t('mkEmpty')));
      const nb = btn(t('mkNew'), '', mkNew, 'plus');
      nb.disabled = mk.rules.length >= mk.limits.maxRules;
      e.append(nb, mk.ui.msg);
      box.replaceChildren(e);
      paintMkMsg();
      return;
    }
    const ui = mk.ui;
    const a = d.action;
    const scroll = h('div', 'mk-scroll');

    // Name and action.
    ui.name = mkIn(d.name, t('mkNamePh'), (v) => { d.name = v; }, 'mk-name');
    ui.name.maxLength = 200;
    scroll.append(mkFld(t('mkName'), ui.name));
    const act = h('div', 'mk-f');
    act.append(h('span', 'mk-l', t('mkAction')), mkSeg(MK_ACTIONS.map((x) => [x, t('act_' + x)]), a, t('mkAction'), (v) => {
      d.action = v;
      if (v === 'mock') {
        if (d.status == null) { d.status = 200; mk.statusTouched = false; }
        if (d.body.kind === 'findReplace') d.body.kind = 'inline';
      } else {
        // A rewrite keeps the server's status and body unless told: the 200 and the empty text a
        // new mock starts with would replace every response (or request body) that matches.
        if (!mk.statusTouched && d.status === 200) d.status = null;
        if (d.body.kind === 'inline' && !d.body.inlineText && d.body.inlineBase64 == null) d.body.kind = 'keep';
      }
      renderMkEditor();
      renderMkList(); // the kind tag of the row
      mkChanged();
    }), h('span', 'mk-hint', t('actHint_' + a)));
    scroll.append(act);

    // Which requests.
    scroll.append(mkSec(t('mkMatch')));
    const g = h('div', 'mk-grid');
    // Hosts and the path as the phone compares them (scheme and path of a pasted URL go, a path
    // gets its "/"); what can never match is told under the field before saving.
    const hostsErr = h('span', 'mk-hint bad');
    const hi = mkIn(mk.hostsText != null ? mk.hostsText : d.hosts.join(', '), t('mkHostsPh'), (v) => {
      mk.hostsText = v;
      d.hosts = mkParseHosts(v).hosts;
      ui.paintTarget();
      ui.paintBypass();
    }, 'mono');
    const hf = mkFld(t('mkHosts'), hi, null, 'span2');
    hf.append(hostsErr);
    g.append(hf);
    const pathRow = h('div', 'mk-pair');
    const setPath = () => {
      const raw = mk.pathText != null ? mk.pathText : (d.path ? d.path.pattern : '');
      const p = mkPathPattern(raw, ui.pathKind);
      d.path = p ? { kind: ui.pathKind, pattern: p } : p === '' ? null : { kind: ui.pathKind, pattern: String(raw).trim() };
      ui.paintTarget();
    };
    ui.pathKind = d.path ? d.path.kind : 'prefix';
    const pk = mkSelect([['prefix', t('mkPathPrefix')], ['glob', t('mkPathGlob')]], ui.pathKind, t('mkPath'), (v) => {
      ui.pathKind = v;
      setPath();
    });
    pk.classList.add('mk-pk');
    const pp = mkIn(mk.pathText != null ? mk.pathText : (d.path ? d.path.pattern : ''), t('mkPathPh'), (v) => {
      mk.pathText = v;
      setPath();
    }, 'mono');
    pathRow.append(pk, pp);
    const pathErr = h('span', 'mk-hint bad');
    const pf = h('div', 'mk-f span2');
    pf.append(h('span', 'mk-l', t('mkPath')), pathRow, pathErr);
    g.append(pf);
    ui.paintTarget = () => {
      const he = mkHostsError(), pe = mkPathError();
      hostsErr.textContent = he ? cap(he) : '';
      hostsErr.hidden = !he;
      hi.classList.toggle('invalid', !!he);
      pathErr.textContent = pe ? cap(pe) : '';
      pathErr.hidden = !pe;
      pp.classList.toggle('invalid', !!pe);
    };
    ui.paintTarget();
    const qRow = h('div', 'mk-pair');
    const qn = mkIn(d.query ? d.query.name : '', t('mkQueryName'), (v) => {
      if (!v.trim()) { d.query = null; return; }
      d.query = { name: v, value: qv.value.trim() ? qv.value : null };
    }, 'mono');
    const qv = mkIn(d.query && d.query.value != null ? d.query.value : '', t('mkQueryValue'), (v) => {
      if (d.query) d.query.value = v.trim() ? v : null;
    }, 'mono');
    qRow.append(qn, qv);
    const qf = h('div', 'mk-f span2');
    qf.append(h('span', 'mk-l', t('mkQuery')), qRow);
    g.append(qf);
    g.append(mkFld(t('mkMethods'), mkIn(d.methods.join(', '), t('mkMethodsPh'), (v) => { d.methods = mkList(v, true); }, 'mono')));
    const appsRow = h('div', 'mk-pair');
    const ai = mkIn(d.apps.join(', '), t('mkAppsPh'), (v) => { d.apps = mkList(v); }, 'mono');
    const ab = btn('', 'sm icon ghost', (e) => {
      e.stopPropagation();
      if (pop.anchor === ab) { closePop(); return; }
      const seen = new Map();
      for (const f of st.byId.values()) if (f.app && f.app.package && !seen.has(f.app.package)) seen.set(f.app.package, f._appName);
      const items = [{ head: t('mkAppsSeen') }];
      if (!seen.size) items.push({ note: t('mkAppsNone') });
      for (const [p, label] of [...seen].sort((x, y) => String(x[1]).localeCompare(String(y[1]), LOCALE))) {
        items.push({ label: `${vis(label)} · ${vis(p)}`, disabled: d.apps.includes(p), onClick: () => { d.apps.push(p); ai.value = d.apps.join(', '); mkChanged(); } });
      }
      const r = ab.getBoundingClientRect();
      openPop(items, r.right - 320, r.bottom + 4, ab);
    }, 'plus');
    ab.title = t('mkAppsSeen');
    ab.setAttribute('aria-label', t('mkAppsSeen'));
    ab.setAttribute('aria-haspopup', 'menu');
    appsRow.append(ai, ab);
    const af = h('div', 'mk-f span2');
    af.append(h('span', 'mk-l', t('mkApps')), appsRow);
    g.append(af);
    const https = h('label', 'check');
    const hc = h('input');
    hc.type = 'checkbox';
    hc.checked = d.httpsOnly;
    hc.addEventListener('change', () => { d.httpsOnly = hc.checked; mkChanged(); });
    https.append(hc, h('span', null, t('ruleHttpsOnly')));
    g.insertBefore(https, af);
    scroll.append(g);
    const bp = h('div', 'ehint warn mk-bp');
    ui.paintBypass = () => {
      const c = mkConflicts(d.hosts);
      bp.hidden = !c.length;
      bp.textContent = c.length ? t('mkBypass', { h: c.map((x) => vis(x)).join(', ') }) : '';
    };
    ui.paintBypass();
    scroll.append(bp);

    // What changes.
    if (a === 'mock' || a === 'rewriteResponse') {
      scroll.append(mkSec(t('mkResponse')));
      const st0 = mkIn(d.status == null ? '' : String(d.status), a === 'mock' ? '200' : t('mkStatusKeep'), (v) => {
        const n = v.trim();
        d.status = n === '' ? null : /^\d+$/.test(n) ? Number(n) : NaN;
        mk.statusTouched = true;
      }, 'mk-status');
      st0.inputMode = 'numeric';
      st0.maxLength = 3;
      scroll.append(mkFld(t('mkStatus'), st0, a === 'mock' ? t('mkStatusMockHint') : t('mkStatusHint')));
      if (a === 'mock') {
        scroll.append(mkFld(t('headers'), mkTable(d.headers, [
          { cls: 'c-k', make: (x) => mkIn(x.name, t('hName'), (v) => { x.name = v; }) },
          { cls: 'c-v', make: (x) => mkIn(x.value, t('hValue'), (v) => { x.value = v; }) },
        ], t('addHeader'), () => ({ name: '', value: '' })), t('mkHeadersHint'), 'mk-wide'));
      } else {
        scroll.append(mkFld(t('mkHeaderOps'), mkOpsTable(d.headerOps, t('mkAddChange'), t('hName')), t('mkHeaderOpsHint'), 'mk-wide'));
      }
    } else {
      scroll.append(mkSec(t('mkRequest')));
      const rg = h('div', 'mk-grid');
      const mi = mkIn(d.method || '', t('mkMethodKeep'), (v) => { d.method = v.trim() ? v.trim().toUpperCase() : null; }, 'mono mk-method');
      rg.append(mkFld(t('mkMethod'), mi));
      rg.append(mkFld(t('mkNewPath'), mkIn(d.newPath || '', t('mkNewPathPh'), (v) => { d.newPath = v.trim() ? v.trim() : null; }, 'mono'), null, 'span2'));
      scroll.append(rg);
      scroll.append(mkFld(t('mkQueryOps'), mkOpsTable(d.queryOps, t('mkAddParam'), t('mkQueryName')), null, 'mk-wide'));
      scroll.append(mkFld(t('mkHeaderOps'), mkOpsTable(d.headerOps, t('mkAddChange'), t('hName')), t('mkReqHeadersHint'), 'mk-wide'));
    }

    // The body.
    scroll.append(mkSec(t('body')));
    const kinds = a === 'mock' ? ['keep', 'inline', 'file'] : ['keep', 'inline', 'file', 'findReplace'];
    if (!kinds.includes(d.body.kind)) d.body.kind = a === 'mock' ? 'inline' : 'keep';
    scroll.append(mkSeg(kinds.map((k) => [k, t(k === 'keep' && a === 'mock' ? 'bk_empty' : 'bk_' + k)]), d.body.kind, t('body'), (v) => {
      d.body.kind = v;
      if (v === 'findReplace' && !d.body.replacements.length) d.body.replacements.push({ find: '', replace: '', regex: false, ignoreCase: false });
      renderMkEditor();
      mkChanged();
    }));
    scroll.append(mkBodyEditor(d, a, ui));

    // The delay.
    scroll.append(mkSec(t('mkDelay')));
    const dl = h('input', 'input mk-delay');
    dl.type = 'number';
    dl.min = '0';
    dl.max = String(mk.limits.delayMaxMs / 1000);
    dl.step = '0.1';
    dl.value = d.delayMs ? String(d.delayMs / 1000) : '0';
    dl.setAttribute('aria-label', t('mkDelay'));
    dl.addEventListener('input', () => {
      const v = Number(String(dl.value).replace(',', '.'));
      d.delayMs = dl.value === '' ? 0 : Number.isFinite(v) ? Math.round(v * 1000) : NaN;
      dl.classList.toggle('invalid', !(d.delayMs >= 0 && d.delayMs <= mk.limits.delayMaxMs));
      mkChanged();
    });
    const dw = h('div', 'mk-pair mk-dw');
    dw.append(dl, h('span', 'mk-unit', t('unitS')));
    scroll.append(mkFld(t('mkDelayL'), dw, t('mkDelayHint', { n: num(mk.limits.delayMaxMs / 1000) })));

    // The foot: delete, the message, undo and save.
    const foot = h('div', 'mk-foot');
    const del = btn(mk.sel === 0 ? t('cancel') : t('mkDelete'), 'sm ghost' + (mk.sel === 0 ? '' : ' mk-del'), mkDelete, mk.sel === 0 ? 'close' : 'trash');
    ui.revert = btn(t('mkRevert'), 'sm ghost', mkRevert);
    ui.save = btn(t('mkSave'), 'sm primary', mkSave, 'check');
    foot.append(del, ui.msg, ui.revert, ui.save);
    box.replaceChildren(scroll, foot);
    scroll.scrollTop = keep;
    paintMkMsg();
    mkChanged(true);
    paintMkBusy();
  }
  function mkBodyEditor(d, a, ui) {
    const b = d.body;
    const out = h('div', 'mk-body');
    if (b.kind === 'keep') {
      out.append(h('div', 'mk-hint', a === 'mock' ? t('mkBodyEmpty') : t('mkBodyKeep')));
      return out;
    }
    if (b.kind === 'inline') {
      if (b.inlineBase64 != null && b.inlineText == null) {
        const bin = h('div', 'bin-box');
        bin.append(h('span', 't', t('mkBinary', { n: fmtSize(b64bytes(b.inlineBase64).length) })),
          btn(t('mkBinToText'), 'sm', () => { delete b.inlineBase64; b.inlineText = ''; renderMkEditor(); mkChanged(); }));
        out.append(bin);
        return out;
      }
      const ta = h('textarea', 'body-ta mk-ta');
      ta.spellcheck = false;
      ta.value = b.inlineText || '';
      ta.setAttribute('aria-label', t('body'));
      ta.placeholder = a === 'mock' ? '{"ok": true}' : '';
      const meta = h('div', 'mk-meta');
      const size = h('span', 'mk-size');
      const toFile = btn(t('mkToFile'), 'sm', mkTextToFile, 'down');
      meta.append(size, toFile);
      ui.paintSize = () => {
        const n = mkBytes(b.inlineText);
        const over = n > mk.limits.inlineMaxBytes;
        size.textContent = over ? t('mkInlineOver', { n: fmtSize(mk.limits.inlineMaxBytes) }) : t('mkInlineSize', { s: fmtSize(n), n: fmtSize(mk.limits.inlineMaxBytes) });
        size.classList.toggle('bad', over);
        toFile.hidden = !over;
        ta.classList.toggle('bad', over);
      };
      ta.addEventListener('input', () => { b.inlineText = ta.value; mkChanged(); });
      ui.code = codeEdit(ta, (s) => {
        const isCt = (x) => x.name.trim().toLowerCase() === 'content-type';
        const row = a === 'mock' ? d.headers.find(isCt) : d.headerOps.find((x) => x.op !== 'remove' && isCt(x));
        const ct = row ? row.value : '';
        return [editLang(ct, s), ct];
      });
      out.append(ui.code.el, meta);
      if (a !== 'rewriteRequest') out.append(h('div', 'mk-hint', a === 'mock' ? t('mkInlineHint') : t('mkWholeHint')));
      return out;
    }
    if (b.kind === 'file') {
      const zone = h('div', 'mk-drop');
      if (mk.up) {
        ui.upT = h('span', 'mk-upt');
        const bar = h('div', 'mk-bar');
        ui.upBar = h('div');
        bar.append(ui.upBar);
        const cancel = btn(t('cancel'), 'sm ghost', () => { if (mk.up) mk.up.xhr.abort(); mk.up = null; renderMkEditor(); });
        zone.append(h('span', 'mk-fname', vis(mk.up.name)), ui.upT, bar, cancel);
        zone.classList.add('busy');
        paintMkUpload();
      } else {
        if (b.file && b.file.id) {
          const info = h('div', 'mk-file');
          info.append(h('span', 'mk-fname', vis(b.file.name || b.file.id)),
            h('span', 'mk-fmeta', [fmtSize(Number(b.file.size) || 0), b.file.mime ? vis(b.file.mime) : ''].filter(Boolean).join(' · ')));
          zone.append(info);
          // A Content-Type kept from another body (a mock made from a text answer) beats the file's.
          const base = (v) => String(v || '').split(';')[0].trim().toLowerCase();
          const ct = a === 'mock' ? d.headers.find((x) => base(x.name) === 'content-type') : null;
          if (ct && base(ct.value) && base(b.file.mime) && base(ct.value) !== base(b.file.mime)) {
            zone.append(btn(t('mkUseFileType', { type: vis(b.file.mime) }), 'sm ghost', () => { ct.value = b.file.mime; renderMkEditor(); mkChanged(); }));
          }
        }
        const pick = btn(b.file && b.file.id ? t('mkPickOther') : t('mkPick'), 'sm', () => pickFiles(false, (f) => mkUpload(f[0])), 'up');
        zone.append(pick, h('span', 'mk-hint', t('mkDrop', { n: fmtSize(mk.limits.uploadMaxBytes) })));
        zone.addEventListener('dragover', (e) => {
          if (!e.dataTransfer || ![...e.dataTransfer.types].includes('Files')) return;
          e.preventDefault();
          e.dataTransfer.dropEffect = 'copy';
          zone.classList.add('over');
        });
        zone.addEventListener('dragleave', (e) => { if (!zone.contains(e.relatedTarget)) zone.classList.remove('over'); });
        zone.addEventListener('drop', (e) => {
          e.preventDefault();
          zone.classList.remove('over');
          const f = e.dataTransfer && e.dataTransfer.files && e.dataTransfer.files[0];
          if (f) mkUpload(f);
        });
      }
      out.append(zone, h('div', 'mk-hint', a === 'rewriteRequest' ? t('mkFileReqHint') : t('mkFileHint')));
      return out;
    }
    // Find and replace.
    out.append(mkTable(b.replacements, [
      { cls: 'c-k', make: (x) => mkIn(x.find, t('mkFind'), (v) => { x.find = v; }, 'mono') },
      { cls: 'c-v', make: (x) => mkIn(x.replace, t('mkReplace'), (v) => { x.replace = v; }, 'mono') },
      { cls: 'c-fl', make: (x) => mkFlags(x) },
    ], t('mkAddPair'), () => ({ find: '', replace: '', regex: false, ignoreCase: false }), mk.limits.maxReplacements));
    out.append(h('div', 'mk-hint', t('mkFrHint', { n: fmtSize(mk.limits.findReplaceMaxBytes) })));
    return out;
  }
  // The regex and ignore-case switches of a find and replace pair, as small toggles.
  function mkFlags(x) {
    const w = h('span', 'mk-flags');
    const tg = (label, title, key) => {
      const b = h('button', 'mk-flag', label);
      b.type = 'button';
      b.title = title;
      b.setAttribute('aria-label', title);
      b.setAttribute('aria-pressed', String(!!x[key]));
      b.addEventListener('click', () => { x[key] = !x[key]; b.setAttribute('aria-pressed', String(x[key])); mkChanged(); });
      return b;
    };
    w.append(tg('.*', t('mkRegex'), 'regex'), tg('Aa', t('mkIgnoreCase'), 'ignoreCase'));
    return w;
  }
  // Hosts of the rule that are bypassed (not decrypted), as the phone compares them.
  function mkConflicts(hosts) {
    const glob = (p, s) => new RegExp('^' + p.split('*').map((x) => x.replace(/[.+?^${}()|[\]\\]/g, '\\$&')).join('.*') + '$').test(s);
    const bare = (x) => {
      const v = x.trim().toLowerCase();
      if (v.startsWith('[')) return v.slice(1).split(']')[0];
      const m = /^([^:]+):\d+$/.exec(v);
      return m ? m[1] : v;
    };
    const hs = hosts.map(bare).filter(Boolean);
    const out = [];
    for (const b of mk.bypass) {
      const bl = b.trim().toLowerCase();
      if (!bl || out.includes(b)) continue;
      if (hs.some((x) => glob(bl, x) || glob(x, bl))) out.push(b);
    }
    return out;
  }

  // ----- From a captured response -----

  async function mkFromFlow(id) {
    const gen = authGen;
    try {
      const res = await fetch(`/api/mocks/from-flow/${encodeURIComponent(id)}`, { credentials: 'same-origin', cache: 'no-store', headers: authHeaders() });
      if (gen !== authGen) return;
      if (res.status === 401) { showLogin(); return; }
      const j = await mkReply(res);
      if (gen !== authGen) return;
      if (res.status === 404) { toast((await flowExists(id)) ? t('unavailable') : t('gone'), true); return; }
      if (!res.ok || !j || !j.rule || typeof j.rule !== 'object') { toast(t('mkFromFlowNo', { e: mkHttpErr(res, j) }), true); return; }
      const r = j.rule;
      r.id = 0;
      mkOpenPanel(r);
    } catch {
      if (gen === authGen) toast(t('noConn'), true);
    }
  }

  // ----- Marks in the list and the detail -----

  function mkRuleId(v) { return Number.isSafeInteger(v) && v > 0 ? v : null; }
  function mkMark(m) {
    if (!m || typeof m !== 'object') return null;
    const o = { req: mkRuleId(m.requestRule), mock: mkRuleId(m.mockRule), resp: mkRuleId(m.responseRule) };
    return o.req || o.mock || o.resp ? o : null;
  }
  function mkTagText(m) { return m.mock ? t('tagMock') : t('tagRewritten'); }
  function mkTagTitle(m) {
    const out = [];
    if (m.req) out.push(t('tagReqTitle', { n: m.req }));
    if (m.mock) out.push(t('tagMockTitle', { n: m.mock }));
    if (m.resp) out.push(t('tagRespTitle', { n: m.resp }));
    return out.join('\n');
  }
  function mkTraceText(tr, m) {
    const parts = [];
    if (m && m.req) parts.push(t('tr_request', { n: m.req }) + (tr && tr.requestBodyChanged ? ', ' + t('tr_body') : ''));
    if (m && m.mock) parts.push(t('tr_mock', { n: m.mock }));
    if (m && m.resp) parts.push(t('tr_response', { n: m.resp }) + (tr && tr.responseBodyChanged ? ', ' + t('tr_body') : ''));
    if (tr && Number.isFinite(tr.delayMs) && tr.delayMs > 0) parts.push(t('tr_delay', { d: fmtDur(tr.delayMs) }));
    for (const s of tr && Array.isArray(tr.skipped) ? tr.skipped : []) {
      if (!s || !mkRuleId(s.ruleId)) continue;
      parts.push(t('tr_skipped', { n: s.ruleId, r: MK_SKIP.includes(s.reason) ? t('sk_' + s.reason) : vis(s.reason || '') }));
    }
    return cap(parts.join(' · '));
  }
  // The cards of what a rule changed: the request before it was rewritten, the response before.
  function mkOrigRequestCard(d) {
    const tr = d.mockTrace, o = tr && tr.originalRequest;
    const m = mkMark(tr && tr.mark);
    if (!o || typeof o !== 'object' || !m || !m.req) return null;
    const rows = [[t('colMethod'), vis(o.method)], ['URL', vis(o.url)]];
    for (const x of Array.isArray(o.headers) ? o.headers : []) if (x && typeof x.name === 'string') rows.push([vis(x.name), vis(x.value)]);
    const size = typeof o.bodyBase64 === 'string' ? b64bytes(o.bodyBase64).length : 0;
    if (tr.requestBodyChanged) rows.push([t('body'), fmtSize(size)]);
    return card(t('origReqMock', { n: m.req }), null, mkCardBody(rows, t('body') + ': ' + (tr.requestBodyChanged ? t('tr_body') : t('mkSameBody'))));
  }
  function mkOrigResponseCard(d) {
    const tr = d.mockTrace;
    const m = mkMark(tr && tr.mark);
    if (!tr || !m || !m.resp) return null;
    const rows = [];
    if (Number.isInteger(tr.originalStatus)) rows.push([t('colStatus'), num(tr.originalStatus)]);
    for (const x of Array.isArray(tr.originalResponseHeaders) ? tr.originalResponseHeaders : []) if (x && typeof x.name === 'string') rows.push([vis(x.name), vis(x.value)]);
    return card(t('origRespMock', { n: m.resp }), null, mkCardBody(rows, t('body') + ': ' + (tr.responseBodyChanged ? t('mkBodyNotKept') : t('mkSameBody'))));
  }
  function mkCardBody(rows, note) {
    const w = h('div', 'card-b flush');
    if (rows.length) w.append(kvTable(rows, 'm hl'));
    w.append(h('div', 'mk-cnote', note));
    return w;
  }

  function mkReset() {
    if (mk.up) { mk.up.xhr.abort(); mk.up = null; }
    clearInterval(mk.timer);
    Object.assign(mk, { loaded: false, enabled: true, active: false, rules: [], bypass: [], sel: null, draft: null, base: '', from: null, busy: false, timer: 0, msg: null, ui: null });
    st.mocksActive = false;
    if (els.mkDlg.open) els.mkDlg.close();
    els.mkList.replaceChildren();
    els.mkEd.replaceChildren();
    renderMkInd();
  }
  els.mkOn.addEventListener('change', () => mkSwitch(els.mkOn.checked));
  els.mkX.addEventListener('click', mkClosePanel);
  els.mkMore.addEventListener('click', (e) => { e.stopPropagation(); mkMoreMenu(els.mkMore); });
  els.mkNewBtn.addEventListener('click', mkNew);
  renderMkInd();

  // ---------- App tree ----------
  //
  // Apps, their hosts, and the method + path (no query) of their requests, with counts. Built
  // from the summaries as they arrive (ingest and removeFlow keep the counts), drawn as a
  // virtual list like the flows: a tick touches only the rows in view.

  const TREE_H = 26;
  const coll = new Intl.Collator(LOCALE, { sensitivity: 'base', numeric: true });
  const newRoot = () => ({ kind: -1, kids: new Map(), list: [], n: 0, path: [], parent: null });
  const tree = { root: newRoot(), rows: [], pool: [], struct: true, raf: false, q: '', cursor: null, open: false, anyOpen: false };

  // Which apps and hosts are open: kept for the tab in sessionStorage (the names come from the
  // traffic), dropped with the session like the drafts.
  const OPEN_KEY = 'hs.treeNodes';
  const nodeId = (n) => n.path.join('\u0000');
  const openNodes = new Set();
  try { for (const k of JSON.parse(sessionStorage.getItem(OPEN_KEY) || '[]')) if (typeof k === 'string') openNodes.add(k); } catch { /* none */ }
  let openSaveTimer = 0;
  function setOpen(n, open) {
    n.open = open;
    if (open) openNodes.add(nodeId(n)); else openNodes.delete(nodeId(n));
    clearTimeout(openSaveTimer);
    openSaveTimer = setTimeout(() => {
      try { if (openNodes.size) sessionStorage.setItem(OPEN_KEY, JSON.stringify(Array.from(openNodes).slice(-2000))); else sessionStorage.removeItem(OPEN_KEY); } catch { /* full */ }
    }, 300);
  }
  function forgetOpenNodes() {
    clearTimeout(openSaveTimer);
    openNodes.clear();
    try { sessionStorage.removeItem(OPEN_KEY); } catch { /* storage may be off */ }
  }

  function treeReset() {
    tree.root = newRoot();
    tree.cursor = null;
    tree.struct = true;
    scheduleTree();
  }
  function makeNode(parent, kind, key, f) {
    const n = { kind, key, parent, kids: new Map(), list: [], n: 0, open: false, qopen: undefined, path: parent.path.concat([key]),
      label: '', sub: '', badge: '', nd: false, name: '' };
    n.open = kind < 2 && openNodes.has(nodeId(n));
    if (kind === 0) {
      n.name = f._appName;
      n.label = vis(n.name);
      n.pkg = f.app && f.app.package ? String(f.app.package) : '';
      n.sub = n.pkg && n.pkg !== f._appName ? vis(n.pkg) : '';
    } else if (kind === 1) {
      n.name = key;
      n.label = vis(key) || '—';
    } else if (f._http) {
      const sp = key.indexOf(' ');
      n.name = key;
      n.badge = key.slice(0, sp);
      n.label = vis(key.slice(sp + 1));
    } else {
      n.badge = PROTO_SHORT[f.protocol] || '?';
      n.proto = f.protocol;
      n.nd = true;
    }
    nodeTexts(n);
    return n;
  }
  // Names that come from the page, not from the traffic: they follow the language.
  function nodeTexts(n) {
    if (n.kind === 0 && (n.key === '' || n.key === SENT_KEY)) n.name = n.label = n.key === '' ? t('noApp') : t('sentApp');
    if (n.nd) n.name = n.label = ndLabel(n.proto);
    n.hay = `${n.badge} ${n.label} ${n.sub}`.toLowerCase();
  }
  // "Collapse all" while something is open, "Expand all" once nothing is: from the nodes as shown.
  function paintFoldBtn() {
    const open = tree.anyOpen;
    const label = open ? t('treeCollapse') : t('treeExpandAll');
    els.treeCollapse.title = label;
    els.treeCollapse.setAttribute('aria-label', label);
    els.treeCollapse.setAttribute('aria-expanded', String(open));
    $('ico-fold').toggleAttribute('hidden', !open);
    $('ico-unfold').toggleAttribute('hidden', open);
  }
  // Apps by name, the unknown app, and below them the requests sent from HttpSapsan.
  const appRank = (n) => (n.key === SENT_KEY ? 2 : n.key === '' ? 1 : 0);
  function cmpNodes(a, b) {
    if (a.kind === 0 && appRank(a) !== appRank(b)) return appRank(a) - appRank(b);
    return coll.compare(a.label, b.label) || (a.badge < b.badge ? -1 : a.badge > b.badge ? 1 : 0);
  }
  function treeCount(f, d) {
    const keys = [f._appKey, f._hostKey, f._ep];
    let p = tree.root;
    p.n += d;
    for (let lvl = 0; lvl < 3; lvl++) {
      let c = p.kids.get(keys[lvl]);
      if (!c) {
        if (d < 0) return;
        c = makeNode(p, lvl, keys[lvl], f);
        p.kids.set(c.key, c);
        let lo = 0, hi = p.list.length;
        while (lo < hi) { const mid = (lo + hi) >> 1; if (cmpNodes(p.list[mid], c) <= 0) lo = mid + 1; else hi = mid; }
        p.list.splice(lo, 0, c);
        tree.struct = true;
      }
      c.n += d;
      if (c.n <= 0) {
        p.kids.delete(c.key);
        const i = p.list.indexOf(c);
        if (i >= 0) p.list.splice(i, 1);
        for (let x = tree.cursor; x; x = x.parent) if (x === c) { tree.cursor = null; break; }
        tree.struct = true;
        return;
      }
      p = c;
    }
  }
  function treeFind(path) {
    let n = tree.root;
    for (const k of path) { n = n.kids.get(k); if (!n) return null; }
    return n;
  }
  const nodeOpen = (n) => (tree.q ? (n.qopen !== undefined ? n.qopen : n._dm || n.open) : n.open);
  function markTree(n, q) {
    let any = false;
    for (const c of n.list) if (markTree(c, q)) any = true;
    n._dm = any;
    n._sm = n.kind >= 0 && n.hay.includes(q);
    return n._sm || any;
  }
  function treeFlatten() {
    const rows = [], q = tree.q;
    if (q) markTree(tree.root, q);
    const walk = (list, inMatch) => {
      for (const n of list) {
        if (q && !(inMatch || n._sm || n._dm)) continue;
        rows.push(n);
        if (n.list.length && nodeOpen(n)) walk(n.list, inMatch || (!!q && n._sm));
      }
    };
    walk(tree.root.list, false);
    tree.rows = rows;
    tree.anyOpen = rows.some((n) => n.list.length && nodeOpen(n));
    paintFoldBtn();
  }
  function scheduleTree() {
    if (!tree.raf && tree.open) { tree.raf = true; requestAnimationFrame(treeRender); }
  }
  const treeSync = scheduleTree;
  const treePaint = scheduleTree;
  function isSel(n) {
    if (filter.app === null || n.path[0] !== filter.app) return false;
    const lvl = filter.ep !== null ? 2 : filter.host !== null ? 1 : 0;
    return n.kind === lvl && (lvl < 1 || n.path[1] === filter.host) && (lvl < 2 || n.path[2] === filter.ep);
  }
  function makeTreeRow() {
    const r = h('div', 'trow');
    r.setAttribute('role', 'treeitem');
    r._tw = h('span', 'tw');
    r._b = h('span', 'badge');
    r._l = h('span', 'tl');
    r._s = h('span', 'ts');
    r._c = h('span', 'tn');
    r.append(r._tw, r._b, r._l, r._s, r._c);
    return r;
  }
  function fillTreeRow(r, n, i) {
    r._i = i;
    const sel = isSel(n), cur = n === tree.cursor, open = n.list.length ? nodeOpen(n) : null;
    if (r._n === n && r._cnt === n.n && r._sel === sel && r._cur === cur && r._open === open) return;
    r._n = n; r._cnt = n.n; r._sel = sel; r._cur = cur; r._open = open;
    r.className = 'trow d' + n.kind + (sel ? ' sel' : '') + (cur ? ' cur' : '') + (n.nd ? ' nd' : '');
    r.setAttribute('aria-level', String(n.kind + 1));
    r.setAttribute('aria-selected', String(sel));
    if (open !== null) r.setAttribute('aria-expanded', String(open)); else r.removeAttribute('aria-expanded');
    r._b.hidden = n.kind !== 2;
    if (n.kind === 2) { r._b.textContent = vis(n.badge).slice(0, 8); r._b.className = 'badge ' + (n.nd ? 'proto' : methodCls(n.badge)); }
    r._l.textContent = n.label;
    r._s.textContent = n.sub;
    r._s.hidden = !n.sub;
    r._c.textContent = num(n.n);
    r._c.title = t('treeFilter');
    r.title = n.kind === 2 ? `${vis(n.badge)} ${n.label}` : n.label + (n.sub ? '\n' + n.sub : '');
  }
  function treeRender() {
    tree.raf = false;
    if (!tree.open) return;
    if (tree.struct) {
      tree.struct = false;
      treeFlatten();
      els.tSpacer.style.height = tree.rows.length * TREE_H + 'px';
      for (const r of tree.pool) r._n = null;
    }
    const sc = els.tScroller, rows = tree.rows;
    const first = Math.max(0, Math.floor(sc.scrollTop / TREE_H) - 4);
    const last = Math.min(rows.length, first + Math.ceil((sc.clientHeight || 600) / TREE_H) + 8);
    els.tWin.style.transform = `translateY(${first * TREE_H}px)`;
    while (tree.pool.length < last - first) { const r = makeTreeRow(); tree.pool.push(r); els.tWin.append(r); }
    for (let k = 0; k < tree.pool.length; k++) {
      const r = tree.pool[k], i = first + k;
      if (i < last) { r.hidden = false; fillTreeRow(r, rows[i], i); } else if (!r.hidden) { r.hidden = true; r._n = null; }
    }
    els.treeEmpty.hidden = rows.length > 0;
    els.treeEmpty.textContent = tree.q ? t('treeNothing') : t('treeWaiting');
  }
  // The list narrowed to an app, a host or an endpoint (again: not any more).
  function filterNode(n) {
    if (isSel(n)) filter.app = filter.host = filter.ep = null;
    else {
      filter.app = n.path[0];
      filter.host = n.kind >= 1 ? n.path[1] : null;
      filter.ep = n.kind >= 2 ? n.path[2] : null;
    }
    onFilterChange();
    if (filter.app !== null) setPart('list');
  }
  // A click: an endpoint opens its newest request, an app or a host folds.
  function clickNode(n) {
    if (n.kind < 2) { toggleNode(n); return; }
    for (let i = st.ids.length - 1; i >= 0; i--) {
      const f = flowOf(st.ids[i]);
      if (f._appKey === n.path[0] && f._hostKey === n.path[1] && f._ep === n.path[2]) { openDetail(f.id); break; }
    }
    scheduleTree();
  }
  function toggleNode(n) {
    if (tree.q) n.qopen = !nodeOpen(n); else setOpen(n, !n.open);
    tree.struct = true;
    scheduleTree();
  }
  function idsOfNode(n) {
    const out = [];
    for (const id of st.ids) {
      const f = flowOf(id);
      if (f._appKey === n.path[0] && (n.kind < 1 || f._hostKey === n.path[1]) && (n.kind < 2 || f._ep === n.path[2])) out.push(id);
    }
    return out;
  }
  // The latest request of every endpoint, in the order the endpoints were first seen.
  function latestPerEndpoint(ids) {
    const m = new Map();
    for (const id of ids) {
      const f = flowOf(id);
      if (f && f._http && f.protocol !== 'WebSocket') m.set(`${f._hostKey} ${f._ep}`, id);
    }
    return [...m.values()];
  }
  function nodeWhat(n) {
    const names = [];
    for (let x = n; x && x.kind >= 0; x = x.parent) names.unshift(x.kind === 2 ? `${x.badge} ${x.name.slice(x.badge.length + 1)}` : x.name);
    return names.join(' · ');
  }
  function rowNode(e) {
    const r = e.target.closest('.trow');
    return r && r._i != null ? [r, tree.rows[r._i]] : [null, null];
  }
  els.tWin.addEventListener('click', (e) => {
    const [r, n] = rowNode(e);
    if (!n) return;
    tree.cursor = n;
    if (e.target === r._c) filterNode(n); else clickNode(n);
    els.tScroller.focus({ preventScroll: true });
  });
  els.tWin.addEventListener('dblclick', (e) => { const [, n] = rowNode(e); if (n && n.kind === 2) pinTab(activeDraft()); });
  els.tWin.addEventListener('contextmenu', (e) => {
    const [, n] = rowNode(e);
    if (!n) return;
    e.preventDefault();
    tree.cursor = n;
    scheduleTree();
    nodeMenu(n, e.clientX, e.clientY);
  });
  function nodeMenu(n, x, y) {
    const ids = idsOfNode(n);
    const items = [{ label: isSel(n) ? t('treeUnfilter') : t('treeFilter'), onClick: () => filterNode(n) }];
    if (n.list.length) items.push({ label: nodeOpen(n) ? t('treeFold') : t('treeExpand'), onClick: () => toggleNode(n) });
    items.push({ sep: true },
      { label: t('coSaveTo'), icon: 'folder', disabled: !ids.length, onClick: () => (n.kind < 2 ? saveFlows(latestPerEndpoint(ids), n.name) : saveFlows(ids)) },
      { label: t('postmanNode'), icon: 'down', disabled: !ids.length, onClick: () => openPostman(ids, ids.length, nodeWhat(n), n.name) },
      { label: t('exportHar'), icon: 'down', disabled: !ids.length, onClick: () => exportHar(ids, `${fileSafe(n.name) || 'node'}-${stamp()}`) },
      { label: t('copyName'), icon: 'copy', onClick: () => copyText(n.kind === 0 && n.pkg ? n.pkg : n.name) },
      { sep: true },
      { label: t('deleteN', { n: requestsN(ids.length) }), icon: 'trash', danger: true, disabled: !ids.length, onClick: () => deleteFlows(ids, true, nodeWhat(n)) });
    openPop(items, x, y, null);
  }
  els.tScroller.addEventListener('scroll', scheduleTree, { passive: true });
  new ResizeObserver(scheduleTree).observe(els.tScroller);
  els.tScroller.addEventListener('keydown', (e) => {
    const rows = tree.rows;
    if (!rows.length || e.altKey || e.ctrlKey || e.metaKey) return;
    let i = tree.cursor ? rows.indexOf(tree.cursor) : -1;
    const n = i >= 0 ? rows[i] : null;
    switch (e.key) {
      case 'ArrowDown': i = Math.min(rows.length - 1, i + 1); break;
      case 'ArrowUp': i = Math.max(0, i - 1); break;
      case 'Home': i = 0; break;
      case 'End': i = rows.length - 1; break;
      case 'ArrowRight':
        if (n && n.list.length && !nodeOpen(n)) { e.preventDefault(); toggleNode(n); return; }
        if (n && n.list.length) i++;
        break;
      case 'ArrowLeft':
        if (n && n.list.length && nodeOpen(n)) { e.preventDefault(); toggleNode(n); return; }
        if (n && n.parent && n.parent.kind >= 0) i = rows.indexOf(n.parent);
        break;
      case 'Enter': case ' ':
        e.preventDefault();
        if (n) clickNode(n);
        return;
      case 'Delete': case 'Backspace':
        e.preventDefault();
        if (n) deleteFlows(idsOfNode(n), true, nodeWhat(n));
        return;
      case 'ContextMenu':
        e.preventDefault();
        if (n) { const r = els.tScroller.getBoundingClientRect(); nodeMenu(n, r.left + 40, r.top + (i + 1) * TREE_H - els.tScroller.scrollTop); }
        return;
      default: return;
    }
    e.preventDefault();
    tree.cursor = rows[Math.max(0, i)];
    const top = Math.max(0, i) * TREE_H, sc = els.tScroller;
    if (top < sc.scrollTop) sc.scrollTop = top;
    else if (top + TREE_H > sc.scrollTop + sc.clientHeight) sc.scrollTop = top + TREE_H - sc.clientHeight;
    scheduleTree();
  });
  let tqTimer = 0;
  els.treeQ.addEventListener('input', () => {
    clearTimeout(tqTimer);
    tqTimer = setTimeout(() => {
      tree.q = els.treeQ.value.trim().toLowerCase();
      const clear = (n) => { n.qopen = undefined; for (const c of n.list) clear(c); };
      clear(tree.root);
      tree.struct = true;
      els.tScroller.scrollTop = 0;
      scheduleTree();
    }, 120);
  });
  els.treeQ.addEventListener('keydown', (e) => {
    if (e.key === 'ArrowDown') { e.preventDefault(); if (!tree.cursor && tree.rows.length) tree.cursor = tree.rows[0]; els.tScroller.focus(); scheduleTree(); }
  });
  // Collapse or expand every app and host (only the shown ones' view while searching).
  els.treeCollapse.addEventListener('click', () => {
    const open = !tree.anyOpen;
    const each = (n) => {
      for (const c of n.list) {
        if (!c.list.length) continue;
        if (tree.q) c.qopen = open; else setOpen(c, open);
        each(c);
      }
    };
    each(tree.root);
    tree.struct = true;
    scheduleTree();
  });
  // ---------- Collections ----------
  //
  // Requests kept on the phone in Postman's format: collections, their folders (a host each, when
  // saved from the traffic) and the requests in them. The phone holds them; this page shows the
  // tree, opens a request in a tab and saves it back.

  const co = { rev: null, list: [], was: [], at: new Map(), turn: 0, loaded: false, open: new Set(), q: '', cursor: '', rows: [], ok: null, texts: null };

  // The core's errors are in English: the known ones in the page's language ('' for the rest).
  const CO_ERRORS = [
    [/^No value for: (.+)$/, 'coNoValue', 'v'],
    [/^The file is not JSON/, 'coErrNotJson'],
    [/^There are (\d+) collections already$/, 'coErrTooMany', 'n'],
    [/^(?:The file is larger than|A collection takes at most) (\d+) MB$/, 'coErrTooLarge', 'n'],
    [/^A collection has at most (\d+) folders and requests$/, 'coErrTooManyItems', 'n'],
    [/^The collection is not there$/, 'coErrGone'],
    [/^The item is not there$/, 'coErrItemGone'],
    [/^There is another variable with the name/, 'coVarTaken'],
    [/^Not a name of a variable/, 'coErrVarName'],
    [/^(?:The URL must start with|The request has no URL)/, 'badUrl'],
    [/^The method is not valid$/, 'badMethod'],
    [/^(?:This is not a Postman collection|This collection has the old format|This is a Postman environment|The collection has no list of items)/, 'coErrFormat'],
    [/^(?:The file is nested too deep|The collection has too many parts|Folders go at most|The collection is broken)/, 'coErrComplex'],
    [/^The storage of the phone/, 'coErrStorage'],
  ];
  function coErr(e) {
    for (const [re, key, v] of CO_ERRORS) {
      const m = re.exec(e);
      if (m) return t(key, v ? { [v]: v === 'n' ? num(Number(m[1])) : m[1] } : undefined);
    }
    return '';
  }

  // null when it did not go through (a message was shown).
  async function coPost(path, body) {
    const gen = authGen;
    let res, j = null;
    try {
      const json = JSON.stringify(body);
      if (json.length > MAX_POST) { toast(t('sendTooBig'), true); return null; }
      res = await postJson('/api/collections' + path, json);
      try { j = await res.json(); } catch { /* no JSON body */ }
    } catch {
      if (gen === authGen) toast(t('noConn'), true);
      return null;
    }
    if (gen !== authGen || res.status === 401) return null;
    if (res.ok) return j || {};
    const e = j && typeof j.error === 'string' ? vis(j.error).slice(0, 300) : '';
    toast(e ? coErr(e) || t('coFailed', { e }) : unavailableOr(res, 'sendHttp'), true);
    return null;
  }
  async function coLoad() {
    const gen = authGen, turn = ++co.turn;
    try {
      const j = await apiJson('/api/collections');
      if (gen !== authGen || !j || !Array.isArray(j.collections)) return;
      co.rev = Number.isSafeInteger(j.revision) ? j.revision : null;
      co.list = j.collections.filter((c) => c && typeof c.id === 'string');
      co.loaded = true;
      renderColls();
      // An older list may lack what was saved since: only the last one asked for decides.
      if (turn === co.turn) coSync();
    } catch (e) {
      if (gen !== authGen || is401(e)) return;
      if (!co.loaded) { els.coEmpty.hidden = false; els.coEmpty.replaceChildren(h('div', null, e instanceof HttpError ? unavailableOr({ status: e.status }, 'sendHttp') : t('noConn'))); }
    }
  }
  // From /api/status and /api/changes: read again when something changed, here or on the phone.
  function coStatus(rev) {
    if (Number.isSafeInteger(rev) && rev !== co.rev) coLoad();
  }
  // Where an item is in a collection: the item and the folder it is in (null: none).
  function coFind(c, id) {
    const walk = (list, up) => {
      for (const n of list || []) {
        const x = n.id === id ? { n, up } : walk(n.items, n);
        if (x) return x;
      }
      return null;
    };
    return c ? walk(c.items, null) : null;
  }
  const coItemAt = (x) => `/api/collections/${encodeURIComponent(x.id)}/items/${encodeURIComponent(x.item)}`;
  // Tells one state of a request on the phone from another (FNV-1a): kept in place of the request.
  function coMark(req) {
    const s = JSON.stringify(req);
    let x = 0x811c9dc5;
    for (let i = 0; i < s.length; i++) x = Math.imul(x ^ s.charCodeAt(i), 0x01000193);
    return s.length + ':' + (x >>> 0).toString(36);
  }
  // The open tabs after the phone's collections changed: one of a request that is gone is no longer
  // tied to it, and the requests of a changed collection are read again.
  function coSync() {
    let cut = false, gone = false;
    for (const d of cmp.drafts) {
      const own = d.coll || d.into;
      if (!own || d.held) continue;
      const c = co.list.find((x) => x.id === own.id), at = d.coll && coFind(c, own.item);
      if (at && at.n.name && at.n.name !== d.name) { d.name = at.n.name; cut = true; }
      if (!d.coll) {
        if (!c) { d.into = null; cut = true; if (cmp.active === d.id) keepField(() => renderReq(d)); }
        else { coTake(d, c); if (d.into.parent && !coFind(c, d.into.parent)) d.into.parent = null; }
      } else if (d.wait || d.failed) continue;
      else if (!at) { coUntie(d, c, co.was.find((x) => x.id === own.id)); cut = gone = true; if (cmp.active === d.id) keepField(() => renderReq(d)); }
      else if (co.at.get(c.id) !== c.updatedMs) coReread(d);
    }
    co.at = new Map(co.list.map((c) => [c.id, c.updatedMs]));
    co.was = co.list;
    if (gone) toast(t('gone'));
    if (cut) { renderDraftTabs(); saveSoon(); }
    // The name of the collection, known only now after a reload.
    if (cmp.ui) paintNote(cmp.ui.d);
  }
  // An unchanged tab shows the request as it is now; one with changes keeps them, and saving asks.
  async function coReread(d) {
    const gen = authGen, at = d.coll, seen = d.seen;
    let c;
    try { c = await apiJson(coItemAt(at)); } catch { return; }
    if (gen !== authGen || d.coll !== at || d.seen !== seen || d.wait || d.failed || !c || !c.request || !cmp.drafts.includes(d)) return;
    d.au = coAu(c);
    if (typeof c.auth === 'string' ? c.auth !== d.auth : d.auth) { d.auth = c.auth || ''; paintNote(d); }
    const mark = coMark(c.request);
    // Saved from here just now: this is how the phone keeps it.
    if (seen == null) { d.seen = mark; saveSoon(); return; }
    if (mark === seen || d.edited) return;
    d.wait = true;
    loadReq(d, c);
  }
  // Before saving over a request that was changed on the phone since the tab read it.
  async function coMayReplace(d) {
    if (d.seen == null) return true;
    const gen = authGen, at = d.coll;
    let c = null;
    // Without an answer the saving itself says what is wrong.
    try { c = await apiJson(coItemAt(at)); } catch { /* said below */ }
    if (gen !== authGen || d.coll !== at) return false;
    if (!c || !c.request || coMark(c.request) === d.seen) return true;
    return await confirmDlg(() => [t('coChanged'), t('coChangedText'), t('mkReplaceOk')]) && gen === authGen && d.coll === at;
  }
  // The authorization in force for a request and what sets it: the request, a folder, or (null) the
  // collection.
  const coAu = (c) => (c.authSet && typeof c.authSet === 'object' && typeof c.authSet.type === 'string' ? { from: typeof c.authFrom === 'string' ? c.authFrom : null, set: c.authSet } : null);
  // A tab no longer (or never) tied to a request takes that authorization along once what set it is
  // gone (or is set on the request itself): the one of its place must not come in unasked.
  // c: the collection as it is now.
  function coTake(d, c) {
    const au = d.au;
    if (!d.into || d.into.auth || !au || !au.from) return;
    if (au.from === d.into.of || !coFind(c, au.from)) d.into.auth = au.set;
  }
  function coReset() {
    co.at.clear();
    Object.assign(co, { rev: null, list: [], was: [], loaded: false, q: '', cursor: '', rows: [] });
    co.open.clear();
    els.coQ.value = '';
    els.coList.replaceChildren();
    if (els.coDlg.open) els.coDlg.close();
  }

  const coKey = (c, n) => (n ? c.id + '/' + n.id : c.id);
  const coName = (n) => vis(n.name) || '-';
  // The name a route gets on saving is "GET /path": the method is in the badge beside it already.
  function routeName(name, m) { const s = vis(name); return s.toUpperCase().startsWith(m.toUpperCase() + ' ') ? s.slice(m.length + 1) : s; }
  function renderColls() {
    if (els.vColls.hidden) return;
    const q = co.q, rows = [];
    const hit = (n) => !q || `${n.method || ''} ${n.name} ${n.url || ''}`.toLowerCase().includes(q);
    // A folder that matches shows all it has; else only the branches with a match.
    const walk = (c, list, depth, all) => {
      let any = false;
      for (const n of list || []) {
        const at = rows.length, own = all || hit(n);
        if (!Array.isArray(n.items)) { if (own) { rows.push({ c, n, depth }); any = true; } continue; }
        const row = { c, n, depth, kids: n.items.length > 0, open: q ? true : co.open.has(coKey(c, n)) };
        rows.push(row);
        const inner = row.open || q ? walk(c, n.items, depth + 1, own) : false;
        if (own || inner) any = true; else rows.length = at;
      }
      return any;
    };
    for (const c of co.list) {
      const at = rows.length, own = hit(c);
      const row = { c, n: null, depth: 0, kids: (c.items || []).length > 0, open: q ? true : co.open.has(c.id) };
      rows.push(row);
      const inner = row.open ? walk(c, c.items, 1, !!q && own) : false;
      if (q && !own && !inner) rows.length = at;
    }
    co.rows = rows;
    els.coSearch.hidden = !co.list.length;
    els.coEmpty.hidden = rows.length > 0 || !co.loaded;
    if (!rows.length && co.loaded) {
      if (co.list.length) els.coEmpty.replaceChildren(h('div', null, t('treeNothing')));
      else els.coEmpty.replaceChildren(h('div', 't', t('coEmpty')), h('div', null, t('coEmptyHint')));
    }
    const d = activeDraft();
    const keep = els.coList.scrollTop;
    els.coList.replaceChildren(...rows.map((r) => coRow(r, d)));
    els.coList.scrollTop = keep;
  }
  function coRow(x, active) {
    const { c, n } = x, folder = !n || Array.isArray(n.items);
    const r = h('div', 'trow co' + (n ? '' : ' d0') + (co.cursor === coKey(c, n) ? ' cur' : '') +
      (!folder && active && active.coll && active.coll.id === c.id && active.coll.item === n.id ? ' sel' : ''));
    r._x = x;
    r.setAttribute('role', 'treeitem');
    r.setAttribute('aria-level', String(x.depth + 1));
    r.style.paddingLeft = 4 + x.depth * 14 + 'px';
    r.append(h('span', 'tw'));
    if (folder) {
      if (x.kids) r.setAttribute('aria-expanded', String(!!x.open));
      if (n) r.append(icon('folder'));
      r.append(h('span', 'tl', n ? coName(n) : coName(c)));
      if (!n) r.append(h('span', 'tn', num(c.count || 0)));
    } else {
      const m = String(n.method || 'GET').toUpperCase();
      r.append(h('span', 'badge ' + methodCls(m), vis(m).slice(0, 8)));
      r.append(h('span', 'tl', routeName(coName(n), m)));
      r.title = `${vis(m)} ${vis(n.url || '')}`;
    }
    const b = btn('', 'sm icon ghost co-more', (e) => { e.stopPropagation(); if (pop.anchor === b) { closePop(); return; } const q = b.getBoundingClientRect(); coMenu(x, q.left, q.bottom + 2, b); }, 'more');
    b.tabIndex = -1;
    b.title = t('moreActions');
    b.setAttribute('aria-label', t('moreActions'));
    r.append(b);
    return r;
  }
  function coToggle(x, open) {
    const k = coKey(x.c, x.n);
    if (open === undefined) open = !co.open.has(k);
    if (open) co.open.add(k); else co.open.delete(k);
    renderColls();
  }
  function coOpen(x) {
    const { c, n } = x;
    const old = cmp.drafts.find((d) => d.coll && d.coll.id === c.id && d.coll.item === n.id && !d.held);
    if (old) { showDraft(old.id); return; }
    openPreview(collDraft({ id: c.id, item: n.id }, String(n.name || ''), String(n.method || 'GET').toUpperCase(), String(n.url || '')));
  }
  function coPick(x) {
    co.cursor = coKey(x.c, x.n);
    if (!x.n || Array.isArray(x.n.items)) coToggle(x); else coOpen(x);
  }
  els.coList.addEventListener('click', (e) => { const r = e.target.closest('.trow'); if (r) { coPick(r._x); els.coList.focus({ preventScroll: true }); } });
  els.coList.addEventListener('dblclick', (e) => { const r = e.target.closest('.trow'); if (r && r._x.n && !r._x.n.items) pinTab(activeDraft()); });
  els.coList.addEventListener('contextmenu', (e) => {
    const r = e.target.closest('.trow');
    if (!r) return;
    e.preventDefault();
    co.cursor = coKey(r._x.c, r._x.n);
    coMenu(r._x, e.clientX, e.clientY, null);
  });
  els.coList.addEventListener('keydown', (e) => {
    if (e.altKey || e.ctrlKey || e.metaKey || !co.rows.length) return;
    let i = co.rows.findIndex((x) => coKey(x.c, x.n) === co.cursor);
    const x = co.rows[i], folder = x && (!x.n || Array.isArray(x.n.items));
    if (e.key === 'ArrowDown') i = Math.min(co.rows.length - 1, i + 1);
    else if (e.key === 'ArrowUp') i = Math.max(0, i - 1);
    else if (e.key === 'Home') i = 0;
    else if (e.key === 'End') i = co.rows.length - 1;
    else if (e.key === 'ArrowRight' && folder && !x.open) { e.preventDefault(); coToggle(x, true); return; }
    else if (e.key === 'ArrowLeft' && folder && x.open) { e.preventDefault(); coToggle(x, false); return; }
    else if ((e.key === 'Enter' || e.key === ' ') && x) { e.preventDefault(); coPick(x); return; }
    else if (e.key === 'Delete' && x) { e.preventDefault(); coDelete(x); return; }
    else return;
    e.preventDefault();
    co.cursor = coKey(co.rows[i].c, co.rows[i].n);
    renderColls();
    els.coList.children[i].scrollIntoView({ block: 'nearest' });
  });
  let coqTimer = 0;
  els.coQ.addEventListener('input', () => { clearTimeout(coqTimer); coqTimer = setTimeout(() => { co.q = els.coQ.value.trim().toLowerCase(); renderColls(); }, 120); });

  function coMenu(x, px, py, anchor) {
    const { c, n } = x, base = '/' + encodeURIComponent(c.id), folder = !n || Array.isArray(n.items);
    const items = [];
    if (folder) {
      items.push({ label: t('newRequest'), icon: 'plus', onClick: () => coNewRequest(x) },
        { label: t('coNewFolder'), icon: 'folder', onClick: async () => {
          const name = await coAsk(() => t('coNewFolder'), () => t('hName'), '', () => t('coCreate'));
          if (name && await coPost(`${base}/folder`, n ? { name, parent: n.id } : { name })) { co.open.add(coKey(c, n)); coLoad(); }
        } });
    } else items.push({ label: t('openSent'), onClick: () => coOpen(x) });
    items.push({ label: t('coRename'), icon: 'edit', onClick: async () => {
      const name = await coAsk(() => t('coRename'), () => t('hName'), n ? n.name : c.name, () => t('mkSave'));
      if (!name || !(await coPost(n ? `${base}/items/${encodeURIComponent(n.id)}` : base, { name }))) return;
      if (n) for (const d of cmp.drafts) if (d.coll && d.coll.id === c.id && d.coll.item === n.id) d.name = name;
      renderDraftTabs();
      coLoad();
    } });
    if (!n) items.push({ label: t('coVars'), icon: 'edit', onClick: () => coVarsDlg(c) }, { label: t('coExport'), icon: 'down', onClick: () => coExport(c) });
    items.push({ sep: true }, { label: t('deleteAction'), icon: 'trash', danger: true, onClick: () => coDelete(x) });
    openPop(items, px, py, anchor);
  }
  async function coDelete(x) {
    const { c, n } = x;
    const ok = await confirmDlg(() => [t('coDelQ', { c: coName(n || c) }), n ? t('coDelItem') : t('coDelColl', { n: requestsN(c.count || 0) }), t('deleteAction')]);
    if (!ok || !(await coPost(`/${encodeURIComponent(c.id)}${n ? '/items/' + encodeURIComponent(n.id) : ''}/delete`, {}))) return;
    // Open tabs of what is gone keep their requests, no longer tied to a collection.
    const gone = new Set();
    const mark = (list) => { for (const i of list || []) { gone.add(i.id); mark(i.items); } };
    if (n) mark([n]);
    for (const d of cmp.drafts) {
      if (d.coll && d.coll.id === c.id && (!n || gone.has(d.coll.item))) coUntie(d, n ? c : null, c);
      if (d.into && d.into.id === c.id) { if (!n) d.into = null; else if (gone.has(d.into.parent)) { if (d.au && gone.has(d.au.from) && !d.into.auth) d.into.auth = d.au.set; d.into.parent = null; } }
    }
    toast(t('deleted'));
    renderWork();
    coLoad();
  }
  // The request of a tab is gone from the phone. c: its collection, if that is still there; was: the
  // collection as it was with the request in it.
  function coUntie(d, c, was) {
    // Not read yet: there is nothing to keep.
    if (d.wait || d.failed) { d.wait = false; d.failed = t('gone'); return; }
    const at = coFind(was, d.coll.item);
    d.into = c ? { id: c.id, name: c.name, parent: at && at.up && coFind(c, at.up.id) ? at.up.id : null, of: d.coll.item } : null;
    coTake(d, c);
    d.coll = d.seen = null;
    if (!c) d.auth = '';
    if (d.src === 'coll') d.src = '';
    d.preview = false;
    // What it shows is kept nowhere else now.
    d.edited = true;
    d.base = null;
  }
  async function coExport(c) {
    const gen = authGen, at = `/api/collections/${encodeURIComponent(c.id)}`;
    try {
      let what = 'export';
      const j = await apiJson(at + '/variables');
      if (gen !== authGen) return;
      // Tokens are among them: whoever gets the file could use them.
      if (j && Array.isArray(j.variables) && j.variables.some((x) => x && x.value)) {
        const v = await coDlg(() => [t('coExportTitle'), t('coExport')], (form) => {
          const l = h('label', 'chk'), on = h('input');
          on.type = 'checkbox';
          l.append(on, h('span', null, t('coExportWith')));
          form.append(h('div', 'dlg-hint', t('coExportText')), l);
          return () => ({ values: on.checked });
        });
        if (!v || gen !== authGen) return;
        if (!v.values) what = 'export-empty';
      }
      const blob = await (await api(`${at}/${what}`)).blob();
      if (gen === authGen) saveBlob(blob, `${fileSafe(c.name) || 'collection'}.postman_collection.json`);
    } catch (e) {
      if (gen === authGen && !is401(e)) toast(t('postmanFailed'), true);
    }
  }
  async function coImportFile(file) {
    if (file.size > 20 * 1024 * 1024) { toast(t('fileTooBig', { n: fmtSize(20 * 1024 * 1024) }), true); return; }
    let json;
    try { json = await file.text(); } catch { toast(t('fileReadErr'), true); return; }
    const j = await coPost('/import', { json });
    if (!j) return;
    if (typeof j.id === 'string') { co.open.add(j.id); co.cursor = j.id; }
    toast(t('coImported', { c: vis(j.name || ''), n: requestsN(Number(j.count) || 0) }));
    coLoad();
  }
  els.coImport.addEventListener('click', () => pickFiles(false, (files) => coImportFile(files[0])));
  els.vColls.addEventListener('dragover', (e) => { if (e.dataTransfer && [...e.dataTransfer.types].includes('Files')) { e.preventDefault(); els.vColls.classList.add('over'); } });
  els.vColls.addEventListener('dragleave', (e) => { if (!els.vColls.contains(e.relatedTarget)) els.vColls.classList.remove('over'); });
  els.vColls.addEventListener('drop', async (e) => {
    els.vColls.classList.remove('over');
    if (!e.dataTransfer || !e.dataTransfer.files.length) return;
    e.preventDefault();
    for (const f of [...e.dataTransfer.files]) await coImportFile(f);
  });
  els.coNew.addEventListener('click', async () => {
    const name = await coAsk(() => t('coNew'), () => t('postmanName'), '', () => t('coCreate'));
    const j = name && await coPost('', { name });
    if (j) { co.cursor = j.id; coLoad(); }
  });
  async function coNewRequest(x) {
    const d = makeDraft(null);
    d.name = '';
    d.into = { id: x.c.id, name: x.c.name, parent: x.n ? x.n.id : null };
    if (addDraft(d) && cmp.ui && cmp.ui.url) { const u = cmp.ui.url; u.focus(); u.setSelectionRange(u.value.length, u.value.length); }
  }

  // ----- The dialog: one question at a time -----

  // build(form) makes the fields and gives a function that reads them (null: not filled in yet).
  // send(what was read): the dialog stays open with all that was typed until it gives true.
  function coDlg(texts, build, send) {
    return new Promise((resolve) => {
      closePop();
      setMenu(false);
      co.texts = () => { const [title, ok] = texts(); els.coTitle.textContent = title; els.coOk.textContent = ok; };
      co.texts();
      els.coForm.replaceChildren();
      const read = build(els.coForm);
      let done = false, busy = false;
      const finish = (v) => {
        if (done) return;
        done = true;
        co.texts = co.ok = null;
        document.body.append(els.toast);
        els.coDlg.removeEventListener('close', onClose);
        if (els.coDlg.open) els.coDlg.close();
        resolve(v);
      };
      // The event comes late: the one of the dialog before may find this one open already.
      const onClose = () => { if (!els.coDlg.open) finish(null); };
      els.coDlg.addEventListener('close', onClose);
      co.ok = async () => {
        const v = busy ? null : read();
        if (v == null) return;
        busy = true;
        try { if (!send || await send(v)) finish(v); } finally { busy = false; }
      };
      els.coDlg.showModal();
      // What went wrong must be seen over the dialog (the top layer).
      els.coDlg.append(els.toast);
      const f = els.coForm.querySelector('input[type="text"]:not([hidden])') || els.coForm.querySelector('select, input');
      if (f) { f.focus(); if (f.select) f.select(); }
    });
  }
  els.coOk.addEventListener('click', () => { if (co.ok) co.ok(); });
  els.coCancel.addEventListener('click', () => els.coDlg.close());
  els.coForm.addEventListener('keydown', (e) => { if (e.key === 'Enter' && e.target instanceof HTMLInputElement) { e.preventDefault(); if (co.ok) co.ok(); } });
  function coField(form, label, value) {
    const l = h('label', 'fld');
    const i = h('input', 'input');
    i.type = 'text';
    i.maxLength = 200;
    i.spellcheck = false;
    i.autocomplete = 'off';
    i.value = value || '';
    i.addEventListener('input', () => i.classList.remove('invalid'));
    l.append(h('span', null, label), i);
    form.append(l);
    return i;
  }
  const coRead = (i) => { const v = i.value.trim(); if (!v) { i.classList.add('invalid'); i.focus(); return null; } return v; };
  function coAsk(title, label, value, ok) {
    return coDlg(() => [title(), ok()], (form) => { const i = coField(form, label(), value); return () => coRead(i); });
  }
  // Which collection, or the name of a new one. what: the text above; name: the request's own name
  // to edit (null: not asked). fresh: what a new collection may be called; one of that name is
  // chosen when there is one, else a new one.
  async function coChoose(what, name, fresh0) {
    if (!co.loaded) await coLoad();
    if (!co.loaded) { toast(t('unavailable'), true); return null; }
    const last = pref.get('lastColl', '');
    const v = await coDlg(() => [t('coSaveTitle'), t('mkSave')], (form) => {
      if (what) form.append(h('div', 'dlg-what', what));
      const n = name == null ? null : coField(form, t('coReqName'), name);
      const l = h('label', 'fld'), sel = h('select', 'input');
      for (const c of co.list) sel.append(new Option(coName(c), c.id));
      sel.append(new Option(t('coNewOpt'), ''));
      const same = fresh0 && co.list.find((c) => c.name === fresh0);
      sel.value = fresh0 ? (same ? same.id : '') : co.list.some((c) => c.id === last) ? last : co.list.length ? co.list[0].id : '';
      l.append(h('span', null, t('coWhich')), sel);
      form.append(l);
      const fresh = coField(form, t('postmanName'), fresh0);
      const paint = () => { fresh.parentElement.hidden = fresh.hidden = sel.value !== ''; };
      sel.addEventListener('change', () => { paint(); if (!fresh.hidden) fresh.focus(); });
      paint();
      return () => {
        const nm = sel.value === '' ? coRead(fresh) : '';
        if (nm == null) return null;
        const rn = n ? coRead(n) : '';
        return rn == null ? null : { id: sel.value, fresh: nm, name: rn };
      };
    });
    if (!v) return null;
    if (!v.id) {
      const j = await coPost('', { name: v.fresh });
      if (!j || typeof j.id !== 'string') return null;
      v.id = j.id;
      v.made = true;
      v.cname = v.fresh;
    } else v.cname = (co.list.find((c) => c.id === v.id) || { name: '' }).name;
    pref.set('lastColl', v.id);
    return v;
  }
  // Captured requests as they are: each goes into the folder of its host, once. name: the host or
  // the app they are of, offered for a new collection.
  async function saveFlows(ids, name) {
    ids = ids.filter((id) => { const f = flowOf(id); return f && f._http && f.protocol !== 'WebSocket'; });
    if (!ids.length) { toast(t('coNothing'), true); return; }
    const one = ids.length === 1 ? flowOf(ids[0]) : null;
    const v = await coChoose(one ? `${vis(one.method.toUpperCase())} ${vis(one._hostKey + one.path)}`.slice(0, 300) : name ? `${vis(name)} · ${requestsN(ids.length)}` : requestsN(ids.length), null, name);
    if (!v) return;
    let added = 0, same = 0, cut = 0, vars = 0;
    const saved = await coPickVars(v, ids, async (variables) => {
      for (let i = 0; i < ids.length; i += 1000) {
        const j = await coPost(`/${encodeURIComponent(v.id)}/flows`, { ids: ids.slice(i, i + 1000), variables });
        if (!j) return i > 0;
        added += Number(j.added) || 0;
        same += Number(j.same) || 0;
        cut += Number(j.withoutBody) || 0;
        vars += Number(j.variables) || 0;
      }
      return true;
    });
    if (!saved) {
      // A collection made for these requests goes with them.
      if (v.made && await coPost(`/${encodeURIComponent(v.id)}/delete`, {})) coLoad();
      return;
    }
    if (added || same) toast([t('coAdded', { c: vis(v.cname), n: num(added) }), same ? t('coSame', { n: num(same) }) : '', vars ? t('coVarsN', { n: num(vars) }) : '', cut ? t('coNoBody', { n: num(cut) }) : ''].filter(Boolean).join(' · '));
    co.open.add(v.id);
    coLoad();
  }
  // Which variables to make of the requests on their way into the collection v: put gets what was
  // ticked, [] for none, and says whether it went through. False when it was called off. The core
  // finds them (collections/proposals.rs).
  async function coPickVars(v, ids, put) {
    const j = await coPost(`/${encodeURIComponent(v.id)}/propose`, { ids });
    if (!j) return false;
    const rows = (Array.isArray(j.variables) ? j.variables : []).filter((p) => p && typeof p.key === 'string' && Array.isArray(p.places) && p.places.length).map((p) => ({ p, on: !!p.ticked }));
    // Only the address of a single request: nothing worth a question.
    if (!rows.length || (ids.length === 1 && rows.length === 1 && !rows[0].p.known)) return put([]);
    // The variables the collection has: another value cannot take the name of one.
    const there = new Map();
    try {
      const a = await apiJson(`/api/collections/${encodeURIComponent(v.id)}/variables`);
      for (const x of a.variables) there.set(x.key, x.value == null ? '' : String(x.value));
    } catch (e) {
      if (is401(e)) return false;
      // The core refuses a taken name as well.
    }
    const place = (x) => `${x.kind === 'base' ? 'URL' : x.kind === 'query' ? t('coVarInUrl', { name: vis(x.name) }) : vis(x.name).replace(/(^|-)[a-z]/g, (m) => m.toUpperCase())} · ${requestsN(Number(x.requests) || 0)}`;
    return !!(await coDlg(() => [t('coVars'), t('mkSave')], (form) => {
      const hold = h('div', 'mk-tbl'), tb = h('table', 'etable co-pick'), body = h('tbody'), foot = h('div', 'card-f');
      for (const x of rows) {
        const tr = h('tr'), on = h('input'), key = cellInput(x.p.key, t('hName'), (s) => { x.p.key = s; key.classList.remove('invalid'); });
        key.maxLength = 120;
        x.key = key;
        on.type = 'checkbox';
        on.checked = x.on;
        on.setAttribute('aria-label', x.p.key);
        const paint = () => { tr.className = x.on ? '' : 'off'; };
        x.set = (v2) => { x.on = on.checked = v2; paint(); };
        on.addEventListener('change', () => x.set(on.checked));
        paint();
        // The requests that have it know it by this name.
        key.readOnly = !!x.p.known;
        const val = cellInput(x.p.value, t('hValue'), (s) => { x.p.value = s; });
        if (x.p.secret) val.classList.add('covered');
        const what = h('div', 'co-where', x.p.places.slice(0, 3).map(place).join(', '));
        if (x.p.update) what.append(' ', h('b', null, t('coVarUpdate')));
        const cell = td('c-v', val);
        cell.append(what);
        tr.append(td('c-on', on), td('c-k', key), cell);
        body.append(tr);
      }
      tb.append(body);
      foot.append(btn(t('coVarsNone'), 'sm ghost', () => rows.forEach((x) => x.set(false))));
      hold.append(tb, foot);
      form.append(h('div', 'dlg-hint', t('coVarsPick', { name: vis(v.cname) })), hold);
      return () => {
        const picked = rows.filter((x) => x.on), names = new Set();
        for (const x of picked) {
          const k = x.p.key = x.p.key.trim();
          if (!k || /[{}]/.test(k) || names.has(k) || (!x.p.known && there.has(k) && there.get(k) !== x.p.value)) { coBadName(x.key, k); return null; }
          names.add(k);
        }
        return picked.map((x) => x.p);
      };
    }, put));
  }
  // The field of a name that no variable can have, or that another one has.
  function coBadName(field, name) {
    field.classList.add('invalid');
    field.focus();
    if (name) toast(t(/[{}]/.test(name) ? 'coErrVarName' : 'coVarTaken'), true);
  }
  // What is in the tab now, with the headers that are switched off too.
  function draftReq(d) {
    if (d.mode === 'mp') mpPrepare(d, cmp.ui && cmp.ui.d === d ? cmp.ui : null, false);
    const p = draftPayload(d);
    return {
      method: p.method || 'GET', url: d.url.trim(), bodyBase64: p.bodyBase64, http1Only: d.http1,
      headers: d.headers.filter((x) => x.name.trim()).map((x) => (x.on ? { name: x.name.trim(), value: x.value } : { name: x.name.trim(), value: x.value, disabled: true })),
    };
  }
  // The request as a collection is to keep it. A captured body of which the phone has only the
  // beginning would pass there for a whole one: unless it was changed by hand, it is left out.
  function coReq(d) {
    const request = draftReq(d), cut = !!d.truncated && !!request.bodyBase64 && coMark(request.bodyBase64) === d.cutBody;
    if (cut) {
      request.bodyBase64 = '';
      request.headers = request.headers.filter((x) => x.name.toLowerCase() !== 'content-encoding');
    }
    return { request, cut };
  }
  async function saveDraftTo(d) {
    if (d.src === 'flow' && !d.edited && d.flowId === d.from) { saveFlows([d.from]); return; }
    const v = await coChoose('', d.name || `${draftMethod(d)} ${draftPath(d).split('?')[0]}`);
    if (v) await coAddRequest(d, v.id, v.cname, v.name, null);
  }
  async function coAddRequest(d, id, cname, name, parent) {
    // The signature after it: a form gets its Content-Type there.
    const { request, cut } = coReq(d), body = { name, request }, sig = draftSig(d);
    // Its own authorization (or none) goes along; for a saved request too.
    const auth = d.into ? d.into.auth : d.coll && d.au && d.au.from === d.coll.item ? d.au.set : null;
    if (auth) body.auth = auth;
    // '': beside the others of the collection, not in the folder of its host.
    if (parent != null) body.parent = parent;
    const j = await coPost(`/${encodeURIComponent(id)}/request`, body);
    if (!j) return;
    if (j.item) {
      d.coll = { id, item: j.item };
      d.into = null;
      d.name = name;
      // Whatever it was made from: it is read again and reverted to as the collection has it.
      d.src = 'coll';
      d.seen = null;
      settled(d, sig, true);
    }
    co.open.add(id);
    toast(t('coAdded', { c: vis(cname), n: num(1) }) + (cut ? ' · ' + t('coNoBody', { n: num(1) }) : ''));
    coLoad();
  }
  // The tab and what is stored are the same again.
  // sig: draftSig of what was stored; the user may have typed on since. redraw: the buttons of the
  // address line change too.
  function settled(d, sig, redraw) {
    clearTimeout(sigTimer);
    d.base = sig;
    d.edited = draftSig(d) !== sig;
    d.preview = false;
    if (redraw && cmp.active === d.id) keepField(() => renderReq(d)); else { paintNote(d); renderDraftTabs(); }
    saveSoon();
  }
  // The field being typed in, with its caret, is there again after draw() has made the fields anew.
  function keepField(draw) {
    // The address line and the parts of the request, the fields of each in their order.
    const parts = () => [els.wTop, ...els.reqBody.children].map((e) => [...e.querySelectorAll('input, select, textarea')]);
    const a = document.activeElement, was = parts(), p = was.findIndex((x) => x.includes(a)), i = p < 0 ? -1 : was[p].indexOf(a);
    const at = i >= 0 && a.selectionStart != null ? [a.selectionStart, a.selectionEnd] : null;
    draw();
    if (i < 0 || a.isConnected) return;
    const b = (parts()[p] || [])[i], label = (e) => e.getAttribute('aria-label');
    if (!b || b === document.activeElement || label(b) !== label(a)) return;
    b.focus({ preventScroll: true });
    if (at && b.selectionStart != null) b.setSelectionRange(...at);
  }
  async function saveToItem(d) {
    // One at a time: a second would find the request changed by the first.
    if (d.saving || d.wait || d.failed || d.busy) return;
    d.saving = true;
    try { await saveItem(d); } finally { d.saving = false; }
  }
  async function saveItem(d) {
    if (d.coll && !(await coMayReplace(d))) return;
    if (!d.coll) {
      if (d.into) {
        const name = await coAsk(() => t('coSaveTitle'), () => t('coReqName'), d.name || `${draftMethod(d)} ${draftPath(d).split('?')[0]}`, () => t('mkSave'));
        if (name) await coAddRequest(d, d.into.id, d.into.name, name, d.into.parent || (d.into.of ? '' : null));
      } else await saveDraftTo(d);
      return;
    }
    const { request, cut } = coReq(d), sig = draftSig(d);
    const j = await coPost(`/${encodeURIComponent(d.coll.id)}/items/${encodeURIComponent(d.coll.item)}`, { request });
    if (!j) return;
    settled(d, sig, false);
    toast(t('coSaved') + (cut ? ' · ' + t('coNoBody', { n: num(1) }) : ''));
    d.seen = null;
    coLoad();
  }

  // ----- Variables -----

  async function coVarsDlg(c) {
    const gen = authGen, at = `/api/collections/${encodeURIComponent(c.id)}/variables`;
    let rows;
    try {
      const j = await apiJson(at);
      if (gen !== authGen) return;
      rows = (j && Array.isArray(j.variables) ? j.variables : []).filter((x) => x && typeof x.key === 'string')
        .map((x) => ({ key: x.key, value: x.value == null ? '' : String(x.value), disabled: !!x.disabled, was: x.key, secret: !!x.secret, uses: Number(x.uses) || 0 }));
    } catch (e) {
      if (gen === authGen && !is401(e)) toast(t('loadFailed', { e: e.message }), true);
      return;
    }
    const before = [...rows];
    await coDlg(() => [`${t('coVars')}: ${coName(c)}`, t('mkSave')], (form) => {
      const hold = h('div', 'mk-tbl');
      const draw = () => {
        const tb = h('table', 'etable'), body = h('tbody');
        tb.append(body);
        rows.forEach((x, i) => {
          const tr = h('tr', x.disabled ? 'off' : null);
          const on = h('input');
          on.type = 'checkbox';
          on.checked = !x.disabled;
          on.setAttribute('aria-label', t('hName'));
          on.addEventListener('change', () => { x.disabled = !on.checked; tr.className = x.disabled ? 'off' : ''; });
          const val = cellInput(x.value, t('hValue'), (s) => { x.value = s; });
          if (x.secret) val.classList.add('covered');
          const key = x.field = cellInput(x.key, t('hName'), (s) => { x.key = s; key.classList.remove('invalid'); });
          key.maxLength = 120;
          tr.append(td('c-on', on), td('c-k', key), td('c-v', val),
            td('c-del', delBtn(() => { rows.splice(i, 1); draw(); })));
          body.append(tr);
        });
        const foot = h('div', 'card-f');
        foot.append(btn(t('coAddVar'), 'sm ghost', () => { rows.push({ key: '', value: '', disabled: false }); draw(); focusLast(hold); }, 'plus'));
        hold.replaceChildren(...(rows.length ? [tb] : []), foot);
      };
      draw();
      form.append(h('div', 'dlg-hint', t('coVarsHint')), hold);
      return () => {
        const kept = rows.filter((x) => x.key.trim() || x.value).map((x) => ({ x, key: x.key.trim() }));
        for (const { x, key } of kept) {
          // An imported collection may have a name twice already: only a name given here is refused.
          if (!key || (key !== x.was && (/[{}]/.test(key) || kept.some((y) => y.x !== x && y.key === key)))) { coBadName(x.field, key); return null; }
        }
        return kept.map(({ x, key }) => ({ key, value: x.value, disabled: x.disabled, was: x.was }));
      };
    }, async (v) => {
      const gone = before.filter((b) => b.uses > 0 && !v.some((x) => x.key === b.was || x.was === b.was));
      if (gone.length && !(await confirmDlg(() => [t('coDelQ', { c: gone.map((x) => vis(x.was)).join(', ') }),
        t('coVarDelText', { n: gone.length === 1 ? num(gone[0].uses) : gone.map((x) => `${vis(x.was)} (${num(x.uses)})`).join(', ') }), t('deleteAction')]))) return false;
      if (!await coPost(`/${encodeURIComponent(c.id)}/variables`, { variables: v })) return false;
      coRenamed(c.id, new Map(v.filter((x) => x.was && x.was !== x.key).map((x) => [x.was, x.key])));
      toast(t('coSaved'));
      coLoad();
      return true;
    });
  }
  // The open requests of a collection get the new names of its variables, as those on the phone did.
  function coRenamed(id, names) {
    if (!names.size) return;
    const put = (s) => s.replace(/\{\{([^{}\r\n]{1,200})\}\}/g, (m, k) => (names.has(k.trim()) ? `{{${names.get(k.trim())}}}` : m));
    for (const d of cmp.drafts) {
      const own = d.coll || d.into;
      if (!own || own.id !== id || d.wait) continue;
      d.url = put(d.url);
      for (const x of d.headers) { x.name = put(x.name); x.value = put(x.value); }
      if (typeof d.text === 'string') d.text = put(d.text);
      for (const f of d.mp) { f.name = put(f.name); if (f.kind === 'text') f.value = put(f.value); }
      if (d.mpPrev) d.mpPrev.text = put(d.mpPrev.text);
      const auth = (a) => (a && Array.isArray(a[a.type]) ? { ...a, [a.type]: a[a.type].map((x) => (x && typeof x.value === 'string' ? { ...x, value: put(x.value) } : x)) } : a);
      if (d.into && d.into.auth) d.into.auth = auth(d.into.auth);
      if (d.au) d.au = { ...d.au, set: auth(d.au.set) };
      if (!d.edited && d.base != null) d.base = draftSig(d);
      // The phone put the new names into its copy too.
      d.seen = null;
      if (cmp.active === d.id) renderReq(d);
    }
    saveSoon();
  }

  // ---------- What was found ----------
  //
  // The security findings of the core (findings.rs): a list in the panel, and one of them in the
  // work area in place of the open tab. The app says the same of each (app/lib/findings.dart).

  const FI_PAGE = 200;
  const FI_TABS = { __proto__: null, Confirmed: 'sure', FalsePositive: 'wrong' };
  const fi = { on: true, rev: null, list: [], saved: [], loaded: false, busy: false, at: 0, tab: 'open', levels: {}, kept: false, key: null, shown: FI_PAGE };
  const FI_TEXT = { __proto__: null,
    SecretKey: 'fdSecret', TokenElsewhere: 'fdTokenElsewhere', PasswordInUrl: 'fdPasswordUrl', TokenInUrl: 'fdTokenUrl', CleartextLogin: 'fdCleartextLogin',
    Cleartext: 'fdCleartext', JwtForgeable: 'fdJwtForge', JwtLong: 'fdJwtLong', PasswordInResponse: 'fdPasswordAnswer', ClientTrusted: 'fdClientTrusted',
    ObjectId: 'fdObjectId', ServerError: 'fdServerError', InternalAddress: 'fdInternal', ServerVersion: 'fdVersion', CardNumber: 'fdCard', PersonalToTracker: 'fdTracker',
    SharedLogin: 'fdSharedLogin', PersonLookup: 'fdLookup', PersonalInUrl: 'fdUrlPerson', PersonalCleartext: 'fdPersonalClear',
    DatabaseLogin: 'fdDatabase', ServerFile: 'fdServerFile', JavaObject: 'fdJavaObject' };
  // OWASP API Security Top 10 (2023), OWASP MASVS and CWE.
  const FI_REFS = { __proto__: null,
    SecretKey: 'CWE-798', TokenElsewhere: 'CWE-201', PasswordInUrl: 'CWE-598', TokenInUrl: 'OWASP API2 · CWE-598', CleartextLogin: 'MASVS-NETWORK-1 · CWE-319',
    Cleartext: 'MASVS-NETWORK-1 · CWE-319', JwtForgeable: 'OWASP API2 · CWE-347', JwtLong: 'OWASP API2 · CWE-613', PasswordInResponse: 'OWASP API3 · CWE-200',
    ClientTrusted: 'OWASP API3 · CWE-915', ObjectId: 'OWASP API1 · CWE-639', ServerError: 'OWASP API8 · CWE-209', InternalAddress: 'OWASP API8 · CWE-200',
    ServerVersion: 'OWASP API8 · CWE-200', CardNumber: 'OWASP API3 · CWE-359', PersonalToTracker: 'MASVS-PRIVACY-1 · CWE-359', SharedLogin: 'OWASP API2 · CWE-798',
    PersonLookup: 'OWASP API1 · CWE-639', PersonalInUrl: 'CWE-598', PersonalCleartext: 'MASVS-NETWORK-1 · CWE-319',
    DatabaseLogin: 'OWASP API3 · CWE-200', ServerFile: 'OWASP API8 · CWE-552', JavaObject: 'CWE-502' };
  const FI_PLACES = { __proto__: null, Url: 'ruleWhereUrl', RequestHeader: 'findingRequestHeader', RequestBody: 'bodyHint', ResponseHeader: 'findingResponseHeader', ResponseBody: 'mockResponseBodyHint' };
  function fiTitle(f) {
    const s = vis(f.subject);
    switch (f.rule) {
      case 'SecretKey': return t(f.place === 'ResponseBody' || f.place === 'ResponseHeader' ? 'fdSecretAnswer' : 'fdSecretSent', { name: s });
      case 'TokenElsewhere': return t('fdTokenElsewhere', { host: s });
      case 'JwtForgeable': return s.startsWith('alg') ? t('fdJwtUnsigned') : t('fdJwtGuessable', { key: s });
      case 'JwtLong': return /^\d+$/.test(s) ? plural('fdJwtLong', Number(s)) : t('fdJwtForever');
      case 'ClientTrusted': return t('fdClientTrusted', { field: s });
      case 'ObjectId': return t('fdObjectId', { name: s });
      case 'ServerError': return t('fdServerError', { what: s });
      case 'ServerFile': return t('fdServerFile', { what: s });
      case 'ServerVersion': return t('fdVersion', { version: s });
      case 'PersonalToTracker': return t(s === 'phone' ? 'fdTrackerPhone' : s === 'location' ? 'fdTrackerLocation' : s === 'iban' ? 'fdTrackerIban' : 'fdTrackerEmail');
      case 'SharedLogin': return t('fdSharedLogin', { login: s });
      case 'PersonalInUrl': return t(s === 'phone' ? 'fdUrlPhone' : 'fdUrlEmail');
      case 'PersonLookup': return t(s === 'phone' ? 'fdLookupPhone' : 'fdLookupEmail');
      case 'Custom': return vis(f.custom && f.custom.title);
      default: return FI_TEXT[f.rule] ? t(FI_TEXT[f.rule]) : vis(f.rule);
    }
  }
  // A rule of the user's that runs a built-in check says what that check says, unless it has its own words.
  function fiSays(f, what) {
    const own = f.rule === 'Custom' ? f.custom || {} : null;
    if (own && own[what]) return vis(own[what]);
    const rule = own ? own.base : f.rule;
    if (what === 'refs') return rule === 'SecretKey' && f.place === 'ResponseBody' ? 'OWASP API3 · CWE-200' : FI_REFS[rule] || '';
    if (!FI_TEXT[rule]) return '';
    if (what === 'why') return t(FI_TEXT[rule] + 'Why');
    return t((rule === 'CleartextLogin' || rule === 'PersonalCleartext' ? 'fdCleartext' : FI_TEXT[rule]) + 'Fix');
  }
  const riskOf = (level) => RISKS[level] || RISKS.Low;
  function riskBadge(level) { const r = riskOf(level); return h('span', 'badge lv ' + r.tone, t(r.name)); }
  const visLines = (s) => s.split('\n').map(vis).join('\n');
  const methodBadge = (m) => h('span', 'badge ' + methodCls(m), vis(m).slice(0, 10));
  // What is not proven by the traffic alone, and what the user said of it.
  function fiState(f) {
    if (f.verdict === 'Confirmed') return h('span', 'badge lv t-ok', t('findingConfirmed'));
    if (f.verdict === 'FalsePositive') return h('span', 'badge lv t-neu', t('findingFalse'));
    return f.found.unproven ? h('span', 'pill', t('findingCheck')) : null;
  }

  // Told by every poll: the list is read again when it may have changed, at most once a second.
  function fiStatus(s) {
    const none = !s || typeof s !== 'object';
    // A phone app that does not have them: no button for them either.
    els.fiBtn.hidden = none;
    if (none) return;
    if ((s.revision !== fi.rev || (s.on !== false) !== fi.on) && Date.now() - fi.at > 1000) fiLoad();
    if (els.ruDlg.open && s.rules !== ru.state && !ru.busy && !ru.reading) ruFetch().then((ok) => { if (ok) renderRu(); });
  }
  function fiLoad() { return fi.busy || (fi.busy = fiRead()); }
  async function fiRead() {
    const gen = authGen;
    try {
      const d = await apiJson('/api/findings');
      if (gen === authGen) fiApply(d);
    } catch { /* the next poll asks again */ } finally { if (gen === authGen) { fi.busy = false; fi.at = Date.now(); } }
  }
  function fiApply(d) {
    fi.rev = d.state.revision;
    fi.on = d.state.on !== false;
    fi.list = (Array.isArray(d.findings) ? d.findings : []).filter((f) => f && typeof f.key === 'string' && f.found);
    // Those the user saved, each with its copy of the request.
    fi.saved = (Array.isArray(d.saved) ? d.saved : []).filter((f) => f && typeof f.key === 'string' && f.found && f.flow && f.flow.id < 0);
    copies.clear();
    for (const f of fi.saved) copies.set(f.flow.id, prep(f.flow));
    // The tabs of the copies that were deleted.
    const gone = new Set(cmp.drafts.filter((x) => x.flowId < 0 && flowGone(x)).map((x) => x.flowId));
    if (gone.size) flowsGone(gone);
    fi.loaded = true;
    if (info && info.finds) fiFollow(info);
    renderFinds();
    renderInfoPane();
  }
  // The same problem of a host in several of its endpoints, with the same mark, is one in the list.
  function fiGroups(list) {
    const by = new Map();
    for (const f of list) {
      const k = JSON.stringify([f.group, f.verdict]);
      if (by.has(k)) by.get(k).push(f); else by.set(k, [f]);
    }
    return [...by.values()];
  }
  const fiKey = (g) => JSON.stringify([g[0].group, g[0].verdict, !!g[0].flow]);
  // What is open, as the core has it now. x.alone: one endpoint, not all that have the problem.
  function fiFollow(x) {
    const keys = new Set(x.finds.map((f) => f.key)), was = x.finds[0];
    const all = x.saved ? fi.saved : fi.list;
    const marked = (v) => all.filter((f) => (x.alone ? keys.has(f.key) : f.group === was.group && f.verdict === v));
    let now = marked(x.verdict);
    if (!now.length) {
      // Marked elsewhere: on the phone, or each on its own.
      const moved = all.find((f) => keys.has(f.key));
      now = moved ? marked(moved.verdict) : x.finds.map((f) => ({ ...f, flows: [] }));
    }
    x.finds = now;
    x.verdict = now[0].verdict;
    if (x.back) fiFollow(x.back);
    fi.key = fiKey((x.back || x).finds);
  }
  function fiReset() {
    copies.clear();
    Object.assign(fi, { on: true, rev: null, list: [], saved: [], loaded: false, busy: false, at: 0, tab: 'open', levels: {}, kept: false, key: null, shown: FI_PAGE });
    info = null;
    els.fiList.replaceChildren();
    els.fiChips.replaceChildren();
    els.infoPane.replaceChildren();
    els.infoPane.hidden = true;
    renderFinds();
  }

  // The chips over a list: [key, label] of each; a click on the chosen one goes back to all.
  function paintChips(box, chips, on, pick) {
    const at = [...box.children].indexOf(document.activeElement);
    const next = (chips.map(([key, label, title]) => {
      const b = h('button', 'fbtn', label);
      b.type = 'button';
      if (title) b.title = title;
      b.setAttribute('aria-pressed', String(on(key)));
      b.addEventListener('click', () => pick(key));
      return b;
    }));
    if (next.length === box.children.length && next.every((b, i) => b.isEqualNode(box.children[i]))) return;
    box.replaceChildren(...next);
    if (at >= 0 && box.children[at]) box.children[at].focus();
  }
  // Draws a list anew under the same scroll and the same focus. The cards that say the same stay
  // as they are: the traffic moves the list every second, and a click or a selection in it is not
  // to be lost. What a card stands for is in its _x, not in its handlers.
  function repaint(box, kids) {
    const a = document.activeElement, key = box.contains(a) ? a.dataset.key : null, top = box.scrollTop;
    const old = new Map([...box.children].filter((e) => e._x).map((e) => [e.dataset.key, e]));
    kids = kids.map((k) => {
      const o = k._x && old.get(k.dataset.key);
      if (!o || !o.isEqualNode(k)) return k;
      o._x = k._x;
      return o;
    });
    const stay = new Set(kids);
    for (const e of [...box.children]) if (!stay.has(e)) e.remove();
    let at = box.firstChild;
    for (const k of kids) if (k === at) at = at.nextSibling; else box.insertBefore(k, at);
    box.scrollTop = top;
    if (key != null) { const b = [...box.querySelectorAll('[data-key]')].find((x) => x.dataset.key === key); if (b) b.focus({ preventScroll: true }); }
  }

  function renderFinds() {
    // By what the user said of them; what is counted in the rail is all but the false ones.
    const by = (v) => fiGroups(fi.list.filter((f) => (FI_TABS[f.verdict] || 'open') === v));
    const sets = { open: by('open'), sure: by('sure'), wrong: by('wrong') }, real = [...sets.open, ...sets.sure];
    const worst = real.some((g) => g[0].found.level === 'High') ? ' bad' : real.some((g) => g[0].found.level === 'Medium') ? '' : ' calm';
    els.fiN.hidden = !real.length;
    els.fiN.textContent = real.length > 99 ? '99+' : String(real.length);
    els.fiN.className = 'n' + worst;
    if (view !== 'finds') return;
    const kept = fiGroups(fi.saved), at = document.activeElement;
    for (const [b, label] of [[els.fiMore, t('findingsSaveFalse')], [els.fiBack, t('findings')], [els.fiKept, t('findingsSaved')]]) { b.title = label; b.setAttribute('aria-label', label); }
    // The saved ones are a list of their own, in place of the others.
    els.fiTitle.textContent = t(fi.kept ? 'findingsSaved' : 'findings');
    els.fiBack.hidden = !fi.kept;
    els.fiKept.hidden = fi.kept || !kept.length;
    els.fiRules.hidden = els.fiMore.hidden = fi.kept;
    els.fiTabBox.hidden = fi.kept || !fi.list.length;
    els.vFinds.classList.toggle('flat', els.fiTabBox.hidden);
    for (const b of els.fiTabs) {
      b.setAttribute('aria-selected', String(b.dataset.fi === fi.tab));
      b.querySelector('.n').textContent = num(sets[b.dataset.fi].length);
    }
    const groups = fi.kept ? kept : sets[fi.tab], on = (!fi.kept && fi.levels[fi.tab]) || new Set();
    const counts = ['High', 'Medium', 'Low'].map((l) => [l, groups.filter((g) => riskOf(g[0].found.level) === RISKS[l]).length]).filter(([, n]) => n);
    // The last one of a level was marked or is gone: nothing to choose there.
    for (const l of on) if (!counts.some(([k]) => k === l)) on.delete(l);
    // All of one level: no choice to offer.
    paintChips(els.fiChips, fi.kept || counts.length < 2 ? [] : counts.map(([l, n]) => [l, `${t(RISKS[l].many)} ${num(n)}`]), (l) => on.has(l), (l) => {
      // Of the tab that is open now: the chips stay when another tab has the same.
      const now = fi.levels[fi.tab] || (fi.levels[fi.tab] = new Set());
      if (!now.delete(l)) now.add(l);
      fiTop();
    });
    const list = fi.kept || !on.size ? groups : groups.filter((g) => [...on].some((l) => riskOf(g[0].found.level) === RISKS[l]));
    const kids = list.slice(0, fi.shown).map(fiCard);
    if (list.length > fi.shown) kids.push(restBtn(list.length - fi.shown, 'fi-more', () => { fi.shown += FI_PAGE; renderFinds(); }));
    repaint(els.fiList, kids);
    els.fiEmpty.hidden = !!list.length;
    if (!list.length) {
      const none = fi.kept ? 'findingsSavedNone' : !fi.list.length ? 'findingsNone' : { open: 'findingsNoOpen', sure: 'findingsNoConfirmed', wrong: 'findingsNoFalse' }[fi.tab];
      els.fiEmpty.replaceChildren(...(!fi.loaded ? [t('loading')] : fi.on || fi.kept || fi.list.length ? [h('div', 't', t(none)), t(none + 'Text')] : [t('findingsOff')]));
    }
    // The button that was pressed is gone: its counterpart takes the focus.
    if (at && at.hidden) (at === els.fiKept ? els.fiBack : at === els.fiBack && !els.fiKept.hidden ? els.fiKept : els.fiTabs[0]).focus();
  }
  // Another part of the findings: from its start.
  function fiTop() {
    fi.shown = FI_PAGE;
    els.fiList.scrollTop = 0;
    renderFinds();
  }
  for (const b of els.fiTabs) b.addEventListener('click', () => { fi.tab = b.dataset.fi; fiTop(); b.scrollIntoView({ block: 'nearest', inline: 'nearest' }); });
  els.fiKept.append(icon('mark'));
  els.fiBack.append(icon('chev'));
  els.fiKept.addEventListener('click', () => { fi.kept = true; fiTop(); });
  els.fiBack.addEventListener('click', () => { fi.kept = false; fiTop(); });
  function restBtn(n, cls, onClick) {
    const b = btn(t('rulesMoreN', { n: num(n) }), cls, onClick);
    b.dataset.key = 'more';
    return b;
  }
  function fiCard(g) {
    const f = g[0], key = fiKey(g), b = h('button', 'fi-card' + (key === fi.key ? ' on' : ''));
    b.type = 'button';
    b.dataset.key = key;
    b._x = g;
    const one = h('span', 'fi-1'), two = h('span', 'fi-2');
    one.append(h('span', null, fiTitle(f.found)), riskBadge(f.found.level));
    if (f.path && g.length === 1) two.append(methodBadge(f.method));
    const u = h('span', 'fi-u', vis(g.length > 1 ? f.host : f.host + f.path));
    u.title = u.textContent;
    two.append(u);
    if (g.length > 1) two.append(h('span', 'fi-n', t('endpointsN', { n: num(g.length) })));
    // A tab says it of all in it; the saved ones are together.
    const state = f.verdict && !f.flow ? null : fiState(f);
    if (state) two.append(state);
    if (g.length === 1 && f.flows.length > 1) two.append(h('span', 'fi-n', '×' + num(f.flows.length)));
    b.append(one, two);
    b.addEventListener('click', () => { fi.key = fiKey(b._x); showInfo({ finds: b._x, verdict: b._x[0].verdict, saved: !!b._x[0].flow, reveal: false, shown: 20 }); renderFinds(); });
    return b;
  }

  // ----- One finding, in the work area -----

  function showInfo(x) {
    info = x;
    els.infoPane.scrollTop = 0;
    renderWork();
  }
  function renderInfoPane() {
    els.infoPane.hidden = !info;
    if (!info) { els.infoPane.replaceChildren(); return; }
    const box = h('div', 'info-in');
    els.infoPane.classList.toggle('wide', info.step != null || !!info.report);
    if (info.finds) fiInfo(box, info.finds);
    if (info.step != null) spInfo(box, info);
    if (info.report) spReportInfo(box, info);
    const was = els.infoPane.firstChild;
    if (was && was._info === info && was.isEqualNode(box)) return;
    box._info = info;
    repaint(els.infoPane, [box]);
  }
  function infoHead(box, title, before, meta, mono) {
    const head = h('div', 'info-h');
    if (before) head.append(before);
    const x = iconBtn('close', t('close'), () => showInfo(null), 'ghost');
    x.dataset.key = 'close';
    head.append(h('h2', mono ? 'mono' : '', title), x);
    const m = h('div', 'info-m');
    m.append(...meta.filter(Boolean));
    box.append(head, m);
  }
  function infoPart(box, title, text) {
    if (!text) return;
    const s = h('div', 'info-s');
    s.append(h('h3', null, title), h('p', null, text));
    box.append(s);
  }
  // A secret as it is shown until asked for: its start tells what it is, dots stand for the rest.
  const masked = (s) => s.slice(0, s.length >= 24 ? 8 : s.length >= 12 ? 3 : 0) + '••••••••';
  function fiInfo(box, g) {
    const f = g[0], back = info.back;
    let to = null;
    if (back) {
      to = iconBtn('chev', t('endpointsN', { n: num(back.finds.length) }), () => showInfo(back), 'ghost back');
      to.dataset.key = 'back';
    }
    const x = f.found, text = String(x.text || ''), secret = x.secret ? String(x.secret) : '', at = secret ? text.indexOf(secret) : -1;
    infoHead(box, fiTitle(x), to, [riskBadge(x.level), fiState(f), h('span', null, fiSays(x, 'refs'))]);

    const card = h('div', 'card'), head = h('div', 'card-h');
    if (f.path) head.append(methodBadge(f.method));
    head.append(h('span', 'fi-u', vis(f.host + f.path)));
    if (at >= 0) {
      const eye = iconBtn('eye', t(info.reveal ? 'hideValue' : 'showValue'), () => { info.reveal = !info.reveal; renderInfoPane(); }, 'ghost');
      eye.dataset.key = 'eye';
      eye.setAttribute('aria-pressed', String(info.reveal));
      head.append(eye);
    }
    const ev = h('div', 'fi-ev');
    if (at < 0) ev.textContent = visLines(text);
    else ev.append(visLines(text.slice(0, at)), h('mark', riskOf(x.level).tone, visLines(info.reveal ? secret : masked(secret))), visLines(text.slice(at + secret.length)));
    card.append(head, ev, h('div', 'fi-pl', FI_PLACES[x.place] ? t(FI_PLACES[x.place]) : ''));
    if (g.length === 1) box.append(card);
    else {
      const s = h('div', 'info-s'), list = h('div', 'card');
      for (const e of g) list.append(fiEndpoint(e));
      s.append(h('h3', null, t('endpointsN', { n: num(g.length) })), list);
      box.append(s);
    }

    infoPart(box, t('findingWhy'), fiSays(x, 'why'));
    infoPart(box, t('findingFix'), fiSays(x, 'fix'));

    const ids = [...new Set(g.flatMap((e) => e.flows))].filter((id) => flowOf(id)).sort((a, b) => b - a);
    if (ids.length) {
      const s = h('div', 'info-s'), list = h('div', 'card');
      for (const id of ids.slice(0, info.shown)) list.append(fiReq(flowOf(id)));
      if (ids.length > info.shown) list.append(restBtn(ids.length - info.shown, 'ghost fi-more', () => { info.shown += 100; renderInfoPane(); }));
      s.append(h('h3', null, `${t('findingRequests')} · ${num(ids.length)}`), list);
      box.append(s);
    }

    const acts = h('div', 'info-b');
    for (const [v, label, cls, ico] of [['Confirmed', 'findingConfirmed', 'ok', 'check'], ['FalsePositive', 'findingFalse', 'no', 'close']]) {
      const b = btn(t(label), cls, () => fiMark(g, f.verdict === v ? null : v), ico);
      b.dataset.key = v;
      b.setAttribute('aria-pressed', String(f.verdict === v));
      // Its requests are gone: there is nothing to say of it any more.
      b.disabled = !!info.busy || !g.some((e) => e.flows.length);
      acts.append(b);
    }
    const kept = new Set(fi.saved.map((e) => e.key)), on = g.every((e) => kept.has(e.key));
    const keep = btn(t(on ? 'findingSaved' : 'findingSave'), on ? 'kept' : '', () => fiSave(g, !on), 'mark');
    keep.dataset.key = 'keep';
    keep.setAttribute('aria-pressed', String(on));
    keep.disabled = !!info.busy || (!on && !g.some((e) => e.flows.length));
    acts.append(keep);
    box.append(acts);
  }
  // One of the endpoints that have the problem; a click opens it with what was found in it.
  function fiEndpoint(f) {
    const b = h('button', 'fi-req');
    b.type = 'button';
    b.dataset.key = 'e' + f.key;
    b.append(methodBadge(f.method), h('span', 'fi-u', vis(f.path)));
    if (f.flows.length > 1) b.append(h('span', 'fi-n', '×' + num(f.flows.length)));
    b.addEventListener('click', () => showInfo({ finds: [f], verdict: f.verdict, saved: info.saved, alone: true, back: info, reveal: false, shown: 20 }));
    return b;
  }
  function fiReq(f) {
    const b = h('button', 'fi-req');
    b.type = 'button';
    b.dataset.key = 'r' + f.id;
    b.append(methodBadge(f.method.toUpperCase()), h('span', 'fi-u', vis(f.host + f.path)), h('span', 'badge ' + TONE[f._sc], statusText(f)), h('span', 'c-dur', f._t));
    b.addEventListener('click', () => openDetail(f.id));
    return b;
  }
  const fiMark = (g, verdict) => fiSend(g, '/api/findings/mark', { verdict }, (x) => { x.verdict = verdict; });
  // Saves findings with a copy of their request, or deletes them from the saved ones once asked.
  async function fiSave(g, on) {
    const at = info;
    if (!on && !(await confirmDlg(() => [t('findingUnsaveTitle'), t('findingUnsaveText'), t('remove')]))) return;
    if (info !== at) return;
    const gone = () => { if (at.saved && info === at) info = at.back || null; };
    await fiSend(g, '/api/findings/save', { saved: on }, () => { if (on) toast(t('findingSavedText')); else gone(); });
    if (!info) renderWork();
  }
  async function fiSend(g, path, body, done) {
    if (info.busy) return;
    const gen = authGen, at = info;
    at.busy = true;
    try {
      const res = await postJson(path, JSON.stringify({ keys: g.map((f) => f.key), ...body }));
      if (gen !== authGen || res.status === 401) return;
      const d = res.ok ? await res.json() : null, bad = d ? '' : await errorOf(res);
      if (gen !== authGen) return;
      // Before it is drawn: a button that is off cannot take the focus back.
      at.busy = false;
      if (d) { done(at); fiApply(d); } else toast(bad, true);
    } catch { if (gen === authGen) toast(t('noConn'), true); } finally {
      at.busy = false;
      if (gen === authGen) renderInfoPane();
    }
  }
  // The false ones to a file, for tuning the rules: the core keeps an example of each.
  async function fiSaveFalse() {
    const gen = authGen;
    try {
      const text = await (await api('/api/findings/false')).text();
      if (gen !== authGen) return;
      if (!JSON.parse(text).examples.length) { toast(t('findingsNoFalse')); return; }
      saveBlob(new Blob([text], { type: 'application/json' }), `httpsapsan-false-${stamp()}.json`);
    } catch (e) { if (gen === authGen && !is401(e)) toast(e instanceof HttpError ? unavailableOr({ status: e.status }, 'sendHttp') : t('noConn'), true); }
  }
  els.fiMore.addEventListener('click', (e) => {
    e.stopPropagation();
    if (pop.anchor === els.fiMore) { closePop(); return; }
    const r = els.fiMore.getBoundingClientRect();
    openPop([{ label: t('findingsSaveFalse'), icon: 'down', onClick: fiSaveFalse }], r.right - 240, r.bottom + 4, els.fiMore);
  });

  // ---------- Steps ----------
  //
  // What was on the phone's screen, and the requests of that moment (steps.rs): a list in the panel,
  // one of them in the work area in place of the open tab, and the report of the picked ones. The
  // app shows the same (app/lib/screens/steps.dart, steps_report.dart).

  const SP_PAGE = 60;
  // of: the place in the list of the step a request is in. picked: ids while steps are being picked.
  const sp = { rev: null, list: [], of: new Map(), loaded: false, busy: false, at: 0, picked: null, shown: SP_PAGE, key: null };
  const SP_WHY = { __proto__: null, protected: ['pictureProtected', 'lock'], hidden: ['pictureHidden', 'noeye'], stopped: ['pictureStopped', 'nopic'], gone: ['pictureGone', 'nopic'] };
  const spName = (i) => t('stepN', { n: num(i + 1) });
  const spTime = (s) => fmtTime(s.startedMs).slice(0, 8);
  const spAt = (id) => sp.list.findIndex((s) => s.id === id);
  const spSide = (s, after) => (after ? s.after : s.before);
  const spFlows = (ids) => ids.map(flowOf).filter(Boolean);
  const spApps = (flows) => [...new Set(flows.filter((f) => f.app).map((f) => vis(f._appName)))];

  // Told by every poll: read again when they may have changed, at most once a second.
  function spStatus(s) {
    const none = !s || typeof s !== 'object';
    els.spBtn.hidden = none;
    if (!none && s.revision !== sp.rev && !sp.busy && Date.now() - sp.at > 1000) spLoad();
  }
  async function spLoad() {
    const gen = authGen;
    sp.busy = true;
    try {
      const d = await apiJson('/api/steps');
      if (gen === authGen) spApply(d);
    } catch { /* the next poll asks again */ } finally { if (gen === authGen) { sp.busy = false; sp.at = Date.now(); } }
  }
  function spApply(d) {
    // Without a picture its place is of the size of the other one.
    const side = (p, other) => { const of = [p, other].find((x) => x && x.width > 0 && x.height > 0) || { width: 9, height: 20 }; return { state: String(p && p.state), width: Number(of.width), height: Number(of.height) }; };
    const ids = (l) => (Array.isArray(l) ? l.filter(validId) : []);
    sp.rev = d.state.revision;
    sp.list = (Array.isArray(d.steps) ? d.steps : []).filter((s) => s && validId(s.id))
      .map((s) => ({ id: s.id, startedMs: s.startedMs, flows: ids(s.flows), background: ids(s.background), before: side(s.before, s.after), after: side(s.after, s.before) }));
    sp.of = new Map(sp.list.flatMap((s, i) => [...s.flows, ...s.background].map((id) => [id, i])));
    sp.loaded = true;
    const here = new Set(sp.list.map((s) => s.id));
    if (sp.picked) for (const id of [...sp.picked]) if (!here.has(id)) sp.picked.delete(id);
    if (!sp.list.length) sp.picked = null;
    // What was open may have been deleted, on the phone for one.
    if (info && ((info.step != null && !here.has(info.step)) || (info.report && !info.report.some((id) => here.has(id))))) { info = null; renderWork(); }
    renderSteps();
    renderInfoPane();
    // The open request may have got into a step, or its pictures have come.
    if (det.d) renderDetail();
  }
  function spReset() {
    for (const u of pics.urls.values()) URL.revokeObjectURL(u);
    pics.urls.clear();
    pics.asked.clear();
    pics.queue.length = 0;
    if (els.spDlg.open) els.spDlg.close();
    Object.assign(sp, { rev: null, list: [], of: new Map(), loaded: false, busy: false, at: 0, picked: null, shown: SP_PAGE, key: null });
    els.spList.replaceChildren();
    renderSteps();
  }

  // ----- Pictures -----
  //
  // The token goes in a header, so a picture has no address of its own: its bytes are read and shown
  // from a blob:, a few at a time to leave connections to the rest. A picture never changes.

  const PICS_KEPT = 300, PICS_AT_ONCE = 3;
  const pics = { urls: new Map(), asked: new Map(), queue: [], busy: 0 };
  const picKey = (id, after) => `${id}/${after ? 'after' : 'before'}`;
  function picUrl(key) {
    const u = pics.urls.get(key);
    // The last used stay the longest.
    if (u) { pics.urls.delete(key); pics.urls.set(key, u); }
    return u;
  }
  function picLoad(key) {
    const u = picUrl(key);
    if (u) return Promise.resolve(u);
    if (!pics.asked.has(key)) pics.asked.set(key, new Promise((done, fail) => { pics.queue.push({ key, done, fail }); picNext(); }));
    return pics.asked.get(key);
  }
  async function picNext() {
    if (pics.busy >= PICS_AT_ONCE || !pics.queue.length) return;
    // The one asked for last: it is what is on the screen now.
    const { key, done, fail } = pics.queue.pop(), gen = authGen;
    pics.busy++;
    try {
      const bytes = new Uint8Array(await (await api('/api/steps/' + key)).arrayBuffer()), type = imageMime(null, bytes);
      if (gen !== authGen || !type) throw new Error('no picture');
      const url = URL.createObjectURL(new Blob([bytes], { type }));
      pics.urls.set(key, url);
      if (pics.urls.size > PICS_KEPT) {
        // Not those on the page: the next drawing would ask for them again.
        const here = new Set([...document.querySelectorAll('.sp-pic img, .sp-stage img')].map((i) => i.src));
        for (const [k, u] of pics.urls) { if (pics.urls.size <= PICS_KEPT) break; if (k === key || here.has(u)) continue; URL.revokeObjectURL(u); pics.urls.delete(k); }
      }
      done(url);
    } catch (e) { fail(e); } finally {
      pics.busy--;
      if (gen === authGen) pics.asked.delete(key);
      picNext();
    }
  }
  const picSeer = new IntersectionObserver((all) => {
    for (const { target: img, isIntersecting } of all) {
      if (!isIntersecting) continue;
      picSeer.unobserve(img);
      picLoad(img.dataset.pic).then((url) => { img.src = url; delete img.dataset.pic; }, (e) => {
        if (!is401(e)) setTimeout(() => { if (img.isConnected) picSeer.observe(img); }, 5000);
      });
    }
  });
  // A picture of a step, or why there is none. small: without the words. url: another in its place.
  // Of the height the styles give it, or of the width there is.
  const spFig = (p) => { const fig = h('figure', 'sp-fig'); fig.style.setProperty('--r', String(p.width / p.height)); return fig; };
  function picBox(s, after, small, url) {
    const p = spSide(s, after), box = h('span', 'sp-pic'), name = t(after ? 'stepAfter' : 'stepBefore');
    box.style.aspectRatio = `${p.width} / ${p.height}`;
    if (p.state !== 'taken') {
      box.classList.add('sp-no');
      const why = SP_WHY[p.state], text = why ? t(why[0]) : p.state === 'awaited' ? t('loading') : '';
      if (why) box.append(icon(why[1]));
      if (small) box.title = text; else box.append(h('span', null, text));
      return box;
    }
    const img = h('img'), key = picKey(s.id, after), src = url || picUrl(key);
    img.alt = name;
    img.draggable = false;
    img.decoding = 'sync';
    if (src) img.src = src; else { img.dataset.pic = key; picSeer.observe(img); }
    box.append(img);
    return box;
  }

  // ----- The list -----

  function renderSteps() {
    if (view !== 'steps') return;
    const picked = sp.picked, all = sp.list.length, top = [];
    // What each of them does it reads when it is clicked: the buttons stay while the list moves.
    const add = (key, e, off) => { e.dataset.key = key; e._x = true; e.disabled = !!off; top.push(e); };
    const title = (text) => top.push(h('span', 'pv-title', text), h('span', 'grow'));
    if (picked) {
      add('stop', iconBtn('close', t('close'), () => spPick(null), 'ghost'));
      title(t('stepsSelectedN', { n: num(picked.size) }));
      add('all', iconBtn('all', t('stepsSelectAll'), () => spPick(new Set(sp.list.map((s) => s.id))), 'ghost'), picked.size === all);
      add('trash', iconBtn('trash', t('deleteAction'), () => spDelete([...sp.picked], true), 'ghost'), !picked.size);
      add('those', btn(t('report'), 'sm', () => spReport([...sp.picked])), !picked.size);
    } else {
      title(t('navSteps'));
      if (all) {
        add('pick', btn(t('choose'), 'sm ghost', () => spPick(new Set())));
        add('report', btn(t('report'), 'sm', () => spReport(sp.list.map((s) => s.id))));
      }
    }
    repaint(els.spTop, top);
    // The newest first, as in the app.
    const kids = [];
    for (let i = all - 1; i >= 0 && kids.length < sp.shown; i--) kids.push(spCard(sp.list[i], i));
    if (all > sp.shown) kids.push(restBtn(all - sp.shown, 'fi-more', () => { sp.shown += SP_PAGE; renderSteps(); }));
    repaint(els.spList, kids);
    els.spEmpty.hidden = !!all;
    if (!all) els.spEmpty.replaceChildren(...(sp.loaded ? [h('div', 't', t('stepsEmptyTitle')), t('stepsEmptyText')] : [t('loading')]));
  }
  function spPick(ids) {
    const at = els.spTop.contains(document.activeElement);
    sp.picked = ids;
    renderSteps();
    // The button that was pressed is gone.
    const b = els.spTop.querySelector('button');
    if (at && b && !els.spTop.contains(document.activeElement)) b.focus();
  }
  function spCard(s, i) {
    const b = h('button', 'sp-card' + (!sp.picked && s.id === sp.key ? ' on' : ''));
    b.type = 'button';
    b.dataset.key = 's' + s.id;
    b._x = s;
    const two = h('span', 'sp-two'), text = h('span', 'sp-t'), one = h('span', 'fi-1');
    two.append(picBox(s, false, true), picBox(s, true, true));
    one.append(h('span', null, spName(i)), h('span', 'fi-n', spTime(s)));
    const flows = spFlows(s.flows), what = [spApps(flows).join(', '), requestsN(s.flows.length)].filter(Boolean).join(' · ');
    const says = h('span', 'fi-2');
    says.append(h('span', null, what));
    text.append(one, says);
    for (const f of flows.slice(0, 2)) {
      const r = h('span', 'fi-2');
      r.append(spBadge(f), h('span', 'fi-u', vis(f._http ? f.path : f._hostKey)));
      text.append(r);
    }
    b.append(two, text);
    if (sp.picked) {
      const on = h('span', 'sp-on');
      on.append(icon('check'));
      b.append(on);
      b.setAttribute('aria-pressed', String(sp.picked.has(s.id)));
    }
    b.addEventListener('click', () => {
      const { id } = b._x;
      if (!sp.picked) { spOpen(id); return; }
      if (!sp.picked.delete(id)) sp.picked.add(id);
      renderSteps();
    });
    return b;
  }
  const spBadge = (f) => (f._http ? methodBadge(f.method.toUpperCase()) : h('span', 'badge proto', PROTO_SHORT[f.protocol] || '?'));
  // Up and down go from step to step, and open them.
  els.spList.addEventListener('keydown', (e) => {
    if ((e.key !== 'ArrowDown' && e.key !== 'ArrowUp') || e.altKey || e.ctrlKey || e.metaKey || !e.target._x) return;
    const to = e.key === 'ArrowDown' ? e.target.nextElementSibling : e.target.previousElementSibling;
    e.preventDefault();
    if (!to) return;
    to.focus();
    if (to._x && !sp.picked) spOpen(to._x.id);
  });
  // picked: those of the list, so the picking is over with them.
  async function spDelete(ids, picked) {
    if (!ids.length || !(await confirmDlg(() => [plural('stepsDeleteTitle', ids.length), t('stepsDeleteText'), t('deleteAction')]))) return;
    const gen = authGen;
    try {
      const res = await postJson('/api/steps/delete', JSON.stringify({ ids }));
      if (gen !== authGen || res.status === 401) return;
      if (!res.ok) { toast(await errorOf(res), true); return; }
      if (picked) sp.picked = null;
      spApply(await res.json());
    } catch { if (gen === authGen) toast(t('noConn'), true); }
  }

  // ----- One step, in the work area -----

  function spOpen(id) {
    // Deleted since the link to it was drawn.
    if (!sp.list.some((s) => s.id === id)) return;
    sp.key = id;
    showInfo({ step: id, rest: false });
    renderSteps();
  }
  function spInfo(box, x) {
    const i = spAt(x.step), s = sp.list[i];
    if (!s) return;
    const flows = spFlows(s.flows), rest = spFlows(s.background);
    infoHead(box, spName(i), null, [h('span', null, fmtDateTime(s.startedMs).slice(0, 19)), h('span', null, spApps(flows).join(', '))]);
    const nav = h('span', 'sp-nav');
    // As in the list: the newer one is over it.
    for (const [ico, to] of [['up', i + 1], ['chev', i - 1]]) {
      const b = iconBtn(ico, sp.list[to] ? spName(to) : t(to > i ? 'goOn' : 'goBack'), () => spOpen(sp.list[to].id), 'ghost');
      b.dataset.key = ico;
      b.disabled = !sp.list[to];
      nav.append(b);
    }
    box.firstChild.lastChild.before(nav);

    const body = h('div', 'sp-body'), shots = h('div', 'sp-shots'), reqs = h('div', 'sp-reqs');
    for (const after of [false, true]) {
      const fig = spFig(spSide(s, after));
      let pic = picBox(s, after);
      if (spSide(s, after).state === 'taken') {
        const b = h('button', pic.className);
        b.type = 'button';
        b.style.aspectRatio = pic.style.aspectRatio;
        b.dataset.key = 'pic' + after;
        b.append(...pic.childNodes);
        b.addEventListener('click', () => spView(s.id, after));
        pic = b;
      }
      fig.append(pic, h('figcaption', null, t(after ? 'stepAfter' : 'stepBefore')));
      shots.append(fig);
    }
    const listOf = (all) => { const c = h('div', 'card'); c.append(...all.map(spReq)); return c; };
    if (flows.length) {
      const part = h('div', 'info-s');
      part.append(h('h3', null, requestsN(flows.length)), listOf(flows));
      reqs.append(part);
    }
    if (rest.length) {
      const part = h('div', 'info-s'), more = h('button', 'lnk', t('stepBackgroundN', { n: num(rest.length) }));
      more.type = 'button';
      more.dataset.key = 'rest';
      more.setAttribute('aria-expanded', String(x.rest));
      more.addEventListener('click', () => { x.rest = !x.rest; renderInfoPane(); });
      part.append(more);
      if (x.rest) part.append(listOf(rest));
      reqs.append(part);
    }
    const acts = h('div', 'info-b'), rep = btn(t('report'), '', () => spReport([s.id]), 'down'), del = btn(t('deleteAction'), '', () => spDelete([s.id]), 'trash');
    rep.dataset.key = 'report';
    del.dataset.key = 'delete';
    acts.append(rep, del);
    reqs.append(acts);
    body.append(shots, reqs);
    box.append(body);
  }
  function spReq(f) {
    if (f._http) return fiReq(f);
    const b = h('button', 'fi-req');
    b.type = 'button';
    b.dataset.key = 'r' + f.id;
    b.append(spBadge(f), h('span', 'fi-u', vis(f._hostKey)), h('span', 'c-dur', f._t));
    b.addEventListener('click', () => openDetail(f.id));
    return b;
  }
  // The way from an open request to its step.
  function spLink(id) {
    const i = sp.of.get(id);
    if (i == null) return null;
    const b = h('button', 'lnk', spName(i)), step = sp.list[i].id;
    b.type = 'button';
    b.title = t('stepOnScreen');
    b.addEventListener('click', () => spOpen(step));
    return b;
  }
  // The pictures of its step among the details of a request.
  function spOfFlow(id) {
    const i = sp.of.get(id);
    if (i == null) return null;
    const s = sp.list[i], b = h('button', 'sp-card');
    b.type = 'button';
    const two = h('span', 'sp-two'), text = h('span', 'sp-t'), one = h('span', 'fi-1');
    two.append(picBox(s, false, true), picBox(s, true, true));
    one.append(h('span', null, spName(i)), h('span', 'fi-n', spTime(s)));
    text.append(one, h('span', 'fi-2', requestsN(s.flows.length)));
    b.append(two, text);
    b.addEventListener('click', () => spOpen(s.id));
    return card(t('stepOnScreen'), null, flush(b));
  }
  const spSig = (id) => { const s = sp.list[sp.of.get(id)]; return s ? [sp.of.get(id), s.flows.length, s.before.state, s.after.state].join(':') : ''; };

  // ----- A picture as large as the window, and painting over it -----

  const big = { keys: null, done: null };
  // Just closed, the dialog still has the focus on a button nobody sees.
  const spLost = () => document.activeElement === document.body || els.spDlg.contains(document.activeElement);
  function spDialog(title, hint, buttons, kid, paint) {
    els.spDTitle.textContent = title;
    els.spDHint.textContent = hint;
    const at = els.spDBtns.contains(document.activeElement) ? document.activeElement.dataset.key : null;
    els.spDBtns.replaceChildren(...buttons);
    // From the last picture there is nowhere to go but out.
    if (at) (buttons.find((b) => b.dataset.key === at && !b.disabled) || buttons[buttons.length - 1]).focus();
    els.spStage.className = 'sp-stage' + (paint ? ' paint' : '');
    els.spStage.replaceChildren(kid);
    if (!els.spDlg.open) { closePop(); els.spDlg.showModal(); }
  }
  els.spDlg.addEventListener('close', () => {
    const { done } = big;
    big.keys = big.done = null;
    els.spStage.replaceChildren();
    if (done) done();
  });

  // From one picture to the next, over all the steps in the order of time. The list may change
  // meanwhile, so the next one is looked for in what it is now.
  function spView(id, after) {
    const place = (p) => p.s.id * 2 + p.a;
    const all = () => sp.list.flatMap((s, i) => [0, 1].filter((a) => spSide(s, a).state === 'taken').map((a) => ({ s, i, a })));
    const near = (p, by) => (by > 0 ? all().find((x) => place(x) > place(p)) : all().filter((x) => place(x) < place(p)).pop());
    let now = all().find((p) => p.s.id === id && p.a === Number(after));
    if (!now) return;
    const spShot = (p) => `${spName(p.i)} · ${t(p.a ? 'stepAfter' : 'stepBefore')}`;
    const go = (by) => { const to = near(now, by); if (to) { now = to; show(); } };
    const way = (by, name) => {
      const to = near(now, by), b = iconBtn('chev', to ? spShot(to) : t(by > 0 ? 'goOn' : 'goBack'), () => go(by), 'ghost ' + name);
      b.disabled = !to;
      b.dataset.key = name;
      return b;
    };
    const show = () => {
      const { s, a } = now, img = h('img');
      img.alt = spShot(now);
      picLoad(picKey(s.id, a)).then((url) => { img.src = url; }, (e) => { if (!is401(e)) img.replaceWith(h('p', null, t('loadFailed', { e: img.alt }))); });
      spDialog(spShot(now), spTime(s), [way(-1, 'back'), way(1, 'right'), iconBtn('close', t('close'), () => els.spDlg.close(), 'ghost')], img, false);
      // What is behind follows, so that closing it leaves the step that was looked at last.
      if (info && info.step != null && info.step !== s.id) spOpen(s.id);
    };
    show();
    // The picture in the step behind, when the one that was pressed is no longer there.
    big.done = () => { const b = els.infoPane.querySelector(`[data-key="pic${!!now.a}"]`); if (b && spLost()) b.focus({ preventScroll: true }); };
    big.keys = (e) => { if (e.key === 'ArrowRight' || e.key === 'ArrowLeft') { e.preventDefault(); go(e.key === 'ArrowRight' ? 1 : -1); } };
  }

  // The rectangles [left, top, right, bottom], from 0 to 1 of the picture's sides. Left in any way it
  // gives those there are.
  function spPaint(title, img, covers) {
    return new Promise((resolve) => {
      covers = covers.slice();
      let from = null, drawn = null;
      const canvas = h('canvas'), g = canvas.getContext('2d'), w = canvas.width = img.naturalWidth, hh = canvas.height = img.naturalHeight;
      const undo = iconBtn('undo', t('undo'), () => { covers.pop(); draw(); }, 'ghost');
      const draw = () => {
        g.drawImage(img, 0, 0);
        // The edge tells a rectangle from a dark screen; it does not get into the report.
        g.strokeStyle = 'rgba(255, 255, 255, .6)';
        g.lineWidth = Math.max(1, w / 400);
        for (const r of drawn ? [...covers, drawn] : covers) {
          // What the one being drawn covers can still be seen.
          g.fillStyle = r === drawn ? 'rgba(0, 0, 0, .55)' : '#000000';
          const [x, y, x2, y2] = spPixels(r, w, hh);
          g.fillRect(x, y, x2 - x, y2 - y);
          g.strokeRect(x, y, x2 - x, y2 - y);
        }
        undo.disabled = !covers.length;
      };
      const at = (e) => { const b = canvas.getBoundingClientRect(), in1 = (v) => Math.min(1, Math.max(0, v)); return [in1((e.clientX - b.left) / b.width), in1((e.clientY - b.top) / b.height)]; };
      const end = (keep) => {
        // One that hardly moved is none.
        if (keep && drawn && (drawn[2] - drawn[0]) * w > 4 && (drawn[3] - drawn[1]) * hh > 4) covers.push(drawn);
        from = drawn = null;
        draw();
      };
      const stage = els.spStage;
      stage.onpointerdown = (e) => { if (e.button) return; e.preventDefault(); stage.setPointerCapture(e.pointerId); from = at(e); };
      stage.onpointermove = (e) => { if (!from) return; const [x, y] = at(e); drawn = [Math.min(from[0], x), Math.min(from[1], y), Math.max(from[0], x), Math.max(from[1], y)]; draw(); };
      stage.onpointerup = () => end(true);
      stage.onpointercancel = () => end(false);
      big.done = () => { stage.onpointerdown = stage.onpointermove = stage.onpointerup = stage.onpointercancel = null; resolve(covers); };
      big.keys = (e) => { if (e.code === 'KeyZ' && (e.ctrlKey || e.metaKey) && !undo.disabled) { e.preventDefault(); undo.click(); } };
      draw();
      spDialog(title, t('reportPaintHint'), [undo, btn(t('done'), 'sm primary', () => els.spDlg.close(), 'check')], canvas, true);
    });
  }
  const spPixels = ([x, y, x2, y2], w, hh) => [Math.floor(x * w), Math.floor(y * hh), Math.ceil(x2 * w), Math.ceil(y2 * hh)];
  // The picture with black pixels in place of the rectangles: nothing is left under them.
  function spPainted(img, covers) {
    const c = h('canvas'), g = c.getContext('2d');
    c.width = img.naturalWidth;
    c.height = img.naturalHeight;
    g.drawImage(img, 0, 0);
    g.fillStyle = '#000000';
    for (const r of covers) { const [x, y, x2, y2] = spPixels(r, c.width, c.height); g.fillRect(x, y, x2 - x, y2 - y); }
    return new Promise((done, fail) => c.toBlob((b) => (b ? done(b) : fail(new Error('no picture'))), 'image/webp', 0.85));
  }

  // ----- The report -----
  //
  // The page cannot tell what is private on a picture, so all of them are looked through before it
  // is saved: the button comes after the last one, and a picture that was not on the screen stops it.

  // changed: by the picture's key, { out, covers, blob, url } of one that is not as it was taken.
  function spReport(ids) {
    if (!ids.length) return;
    if (sp.picked) spPick(null);
    showInfo({ report: ids, hide: true, bodies: true, changed: new Map(), seen: new Set(), busy: false });
  }
  const spChosen = (x) => { const ids = new Set(x.report); return sp.list.map((s, i) => ({ s, i })).filter(({ s }) => ids.has(s.id)); };
  const spEye = new IntersectionObserver((all) => {
    for (const { target, intersectionRatio } of all) {
      const img = target.querySelector('img');
      if (intersectionRatio < 0.5 || !img || !target._x) continue;
      const seen = () => { target._x.seen.add(target.dataset.pk); spEye.unobserve(target); };
      if (img.src && img.complete) seen();
      // Looked at again once it has come.
      else img.addEventListener('load', () => { spEye.unobserve(target); spEye.observe(target); }, { once: true });
    }
  }, { threshold: 0.5 });
  function spReportInfo(box, x) {
    const chosen = spChosen(x);
    infoHead(box, t('report'), null, [h('span', null, chosen.length === 1 ? spName(chosen[0].i) : `${t('navSteps')}: ${num(chosen.length)}`)]);
    const opts = h('div', 'card sp-opts');
    for (const [k, label, says, warn] of [['hide', 'reportHide', x.hide ? 'reportHideOn' : 'reportHideOff', !x.hide], ['bodies', 'reportBodies']]) {
      const l = h('label', 'check'), c = h('input'), one = h('div');
      c.type = 'checkbox';
      c.checked = x[k];
      // A property is not seen by isEqualNode.
      c.toggleAttribute('checked', x[k]);
      c.dataset.key = k;
      c.addEventListener('change', () => { x[k] = c.checked; renderInfoPane(); });
      l.append(c, t(label));
      one.append(l);
      if (says) one.append(h('p', warn ? 'warn' : '', t(says)));
      opts.append(one);
    }
    box.append(opts);
    const say = h('div', 'info-s'), all = h('div', 'sp-steps');
    say.append(h('p', null, t('reportReview')));
    for (const { s, i } of chosen) {
      const one = h('div', 'info-s'), head = h('h3', null, spName(i)), shots = h('div', 'sp-shots');
      head.append(h('span', null, spTime(s)));
      for (const after of [false, true]) shots.append(spFigure(x, s, i, after));
      one.append(head, shots);
      all.append(one);
    }
    const save = btn(t('reportSave'), 'primary', () => spSave(x), 'down'), acts = h('div', 'info-b');
    save.dataset.key = 'save';
    save.disabled = x.busy;
    acts.append(save);
    box.append(say, all, acts);
  }
  function spFigure(x, s, i, after) {
    const key = picKey(s.id, after), now = x.changed.get(key), taken = spSide(s, after).state === 'taken', out = !!now && now.out;
    const fig = spFig(spSide(s, after)), cap = h('figcaption', 'sp-cap');
    let pic;
    if (taken && out) {
      pic = h('span', 'sp-pic sp-no');
      pic.style.aspectRatio = `${spSide(s, after).width} / ${spSide(s, after).height}`;
      pic.append(icon('nopic'), h('span', null, t('reportTakenOut')));
    } else pic = picBox(s, after, false, now && now.url);
    cap.append(h('span', null, t(after ? 'stepAfter' : 'stepBefore')));
    if (taken) {
      const add = (ico, label, name, onClick) => { const b = iconBtn(ico, t(label), onClick, 'ghost'); b.dataset.key = name + key; b.disabled = x.busy; cap.append(b); };
      // One takes the place of the other, with the focus.
      if (out) add('undo', 'reportPutBack', 'out', () => { now.out = false; renderInfoPane(); });
      else {
        add('brush', 'reportPaint', 'paint', () => spCover(x, s, i, after));
        add('nopic', 'reportTakeOut', 'out', () => { x.changed.set(key, { covers: [], ...now, out: true }); renderInfoPane(); });
        if (!x.seen.has(key)) { pic._x = x; pic.dataset.pk = key; spEye.observe(pic); }
      }
    }
    fig.append(pic, cap);
    return fig;
  }
  // The buttons rest while a picture loads or is painted over and while the file is made: a report
  // is not saved in the middle of it. The one that was pressed has the focus again afterwards.
  function spRest(x, on) {
    if (on) x.at = els.infoPane.contains(document.activeElement) ? document.activeElement.dataset.key : null;
    x.busy = on;
    if (info !== x) return;
    renderInfoPane();
    const b = !on && x.at && spLost() && [...els.infoPane.querySelectorAll('[data-key]')].find((e) => e.dataset.key === x.at);
    if (b) b.focus({ preventScroll: true });
  }
  async function spCover(x, s, i, after) {
    if (x.busy) return;
    const key = picKey(s.id, after), now = x.changed.get(key) || { covers: [], out: false }, gen = authGen;
    let covers = null;
    spRest(x, true);
    try {
      const img = new Image();
      img.src = await picLoad(key);
      await img.decode();
      // Something else was opened while it was loading.
      if (gen !== authGen || info !== x || els.spDlg.open) return;
      covers = await spPaint(`${spName(i)} · ${t(after ? 'stepAfter' : 'stepBefore')}`, img, now.covers);
      if (gen !== authGen) return;
      const blob = covers.length ? await spPainted(img, covers) : null;
      if (gen !== authGen) return;
      if (now.url) URL.revokeObjectURL(now.url);
      x.changed.set(key, { covers, out: false, blob, url: blob && URL.createObjectURL(blob) });
    } catch (e) {
      if (gen !== authGen || is401(e)) return;
      // It goes nowhere with what was to be hidden on it.
      if (covers) x.changed.set(key, { covers, out: true });
      toast(t('loadFailed', { e: t('navSteps') }), true);
    } finally {
      if (gen === authGen) spRest(x, false);
    }
  }
  async function spSave(x) {
    if (x.busy) return;
    const chosen = spChosen(x), gen = authGen;
    const goes = (s, after) => spSide(s, after).state === 'taken' && !(x.changed.get(picKey(s.id, after)) || {}).out;
    const missed = chosen.flatMap(({ s }) => [false, true].filter((a) => goes(s, a)).map((a) => picKey(s.id, a))).find((k) => !x.seen.has(k));
    if (missed) {
      const el = [...els.infoPane.querySelectorAll('[data-pk]')].find((e) => e.dataset.pk === missed);
      if (el) el.scrollIntoView({ block: 'center' });
      toast(t('reportReview'));
      return;
    }
    spRest(x, true);
    try {
      const about = await apiJson('/api/steps/about');
      const picture = async (s, after) => {
        const p = spSide(s, after), now = x.changed.get(picKey(s.id, after));
        if (!goes(s, after)) return { instead: p.state === 'taken' ? t('reportTakenOut') : SP_WHY[p.state] ? t(SP_WHY[p.state][0]) : '' };
        return now && now.blob ? { painted: bytesB64(new Uint8Array(await now.blob.arrayBuffer())) } : {};
      };
      const day = (s) => fmtDateTime(s.startedMs).slice(0, 10), days = [...new Set(chosen.map(({ s }) => day(s)))];
      const flows = chosen.flatMap(({ s }) => spFlows(s.flows)), apps = new Map(flows.filter((f) => f.app).map((f) => [String(f.app.package), String(f.app.label || f.app.package)]));
      const versions = new Map((Array.isArray(about.apps) ? about.apps : []).map((a) => [a.package, a.version]));
      const zone = -new Date(chosen[0].s.startedMs).getTimezoneOffset(), away = Math.abs(zone);
      const steps = [];
      for (const { s, i } of chosen) {
        steps.push({ id: s.id, title: spName(i), time: days.length > 1 ? `${day(s)} ${spTime(s)}` : spTime(s), background: t('stepBackgroundN', { n: num(s.background.length) }),
          before: await picture(s, false), after: await picture(s, true) });
      }
      const res = await postJson('/api/steps/report', JSON.stringify({
        language: LANG,
        title: apps.size ? [...apps.values()].slice(0, 3).join(', ') : t('navSteps'),
        about: [
          ...[...apps].map(([p, label]) => `${[label, versions.get(p)].filter(Boolean).join(' ')} · ${p}`),
          about.phone,
          `HttpSapsan ${st.version}`.trim(),
          `${days.join(', ')}, UTC${zone < 0 ? '-' : '+'}${p2(Math.floor(away / 60))}:${p2(away % 60)}`,
        ].filter(Boolean),
        notes: [x.hide && t('reportNoteHidden'), t('reportNoteTime')].filter(Boolean),
        steps,
        showSecrets: !x.hide,
        bodies: x.bodies,
        words: { before: t('stepBefore'), after: t('stepAfter'), request: t('tabRequest'), response: t('tabResponse'), messages: t('reportMessages'), hidden: t('reportHidden'), cut: t('reportCut'),
          notDecrypted: t('notDecrypted'), ms: t('unitMs'), s: t('unitS'), b: t('unitB'), kb: t('unitKB'), mb: t('unitMB'), point: fixed(1.5, 1)[1] },
      }));
      if (gen !== authGen || res.status === 401) return;
      if (!res.ok) { toast(res.status === 413 ? t('reportTooBig') : await errorOf(res), true); return; }
      saveBlob(await res.blob(), `httpsapsan-steps-${stamp()}.html`);
    } catch (e) {
      if (gen === authGen && !is401(e)) toast(e instanceof HttpError ? unavailableOr({ status: e.status }, 'sendHttp') : t('noConn'), true);
    } finally {
      if (gen === authGen) spRest(x, false);
    }
  }

  // ---------- Security rules ----------
  //
  // The rules the findings are made by: the built-in ones, read only but for their switch, and the
  // user's own with an editor (security_rules.rs; the same screen is app/lib/screens/security_rules.dart).

  const RU_PAGE = 20, RU_MAX = 200;
  // The lists of a built-in rule that one's own rule may have in its own words.
  const RU_WORDS = ['fields', 'values', 'value_parts', 'objects', 'headers', 'name_contains', 'path_without'];
  const RU_PLACES = [['url', 'ruleWhereUrl'], ['request_header', 'ruleWhereReqHeader'], ['request_body', 'ruleWhereReqBody'], ['response_header', 'ruleWhereRespHeader'], ['response_body', 'ruleWhereRespBody']];
  const RU_LEVELS = { __proto__: null, high: RISKS.High, medium: RISKS.Medium, low: RISKS.Low };
  // sel: the id of the rule on the right, '' for a new one, null for none. draft: the copy of one's own rule in the editor.
  const ru = { loaded: false, busy: false, reading: false, state: null, builtin: [], words: new Map(), switches: {}, mine: [], q: '', on: null, level: null, sort: 'id', shown: [RU_PAGE, RU_PAGE],
    sel: null, draft: null, base: '', fault: '', msg: null, typing: 0 };
  const ruBadge = (level) => { const r = RU_LEVELS[level] || RISKS.Medium; return h('span', 'badge lv ' + r.tone, t(r.name)); };
  const ruMine = (id) => ru.mine.find((r) => r.id === id);
  const ruBuiltin = (id) => ru.builtin.find((r) => r.id === id);
  // Low built-in rules are off until turned on.
  const ruOn = (r, mine) => (mine ? r.enabled !== false : typeof ru.switches[r.id] === 'boolean' ? ru.switches[r.id] : r.level !== 'low');

  async function ruFetch() {
    const gen = authGen;
    ru.reading = true;
    try {
      const d = await apiJson('/api/rules');
      if (gen !== authGen) return false;
      // The first read failed and was said so: now it is there.
      if (!ru.loaded) ruSay('');
      ruApply(d);
      return true;
    } catch (e) {
      if (gen === authGen && !is401(e)) ruSay(e instanceof HttpError ? unavailableOr({ status: e.status }, 'sendHttp') : t('noConn'), true);
      return false;
    } finally { if (gen === authGen) ru.reading = false; }
  }
  function ruApply(d) {
    ru.state = d.state.rules;
    ru.switches = d.switches || {};
    ru.mine = Array.isArray(d.mine) ? d.mine : [];
    if (!ru.loaded) {
      // The lists they name ($password_fields) are put in their place.
      const { lists, rules } = d.builtin;
      const named = (x) => typeof x === 'string' && x.startsWith('$');
      ru.builtin = rules.map((r) => Object.fromEntries(Object.entries(r).map(([k, v]) => [k, Array.isArray(v) ? v.flatMap((x) => (named(x) ? lists[x.slice(1)] : [x])) : v])));
      // Those of its lists that can be changed: made only of the file's lists, as the core wants them.
      ru.words = new Map(rules.map((r) => [r.id, RU_WORDS.filter((k) => Array.isArray(r[k]) && r[k].every(named))]));
      ru.loaded = true;
    }
    // One's own rule changed or gone meanwhile (on the phone, in another tab).
    if (ru.sel && ru.draft && !ruDirty()) { const r = ruMine(ru.sel); ruEdit(r ? r.id : null, r); }
  }
  function ruSay(text, bad) { ru.msg = text ? { text, bad: !!bad } : null; if (els.ruDlg.open) ruPaintMsg(); }
  function ruPaintMsg() {
    const m = els.ruEd.querySelector('.mk-msg');
    if (!m) return;
    m.className = 'mk-msg' + (ru.msg ? (ru.msg.bad ? ' bad' : ' ok') : '');
    m.textContent = ru.msg ? ru.msg.text : '';
  }
  // Saves one's own rules as a whole: fn makes the new list from the one the phone has now.
  async function ruMutate(fn) {
    if (ru.busy) return false;
    const gen = authGen;
    ru.busy = true;
    ruPaintBusy();
    try {
      for (let i = 0; i < 4; i++) {
        const next = fn(ru.mine.slice());
        if (next.length > RU_MAX) { ruSay(t('me_maxRules', { n: num(RU_MAX) }), true); return false; }
        const res = await fetch('/api/rules', { method: 'PUT', credentials: 'same-origin', cache: 'no-store',
          headers: authHeaders({ 'Content-Type': 'application/json' }), body: JSON.stringify({ state: ru.state, mine: next }) });
        if (gen !== authGen) return false;
        if (res.status === 401) { showLogin(); return false; }
        // Changed on the phone or in another tab since they were read: once more over what is there.
        if (res.status === 409) { if (!(await ruFetch())) return false; continue; }
        if (!res.ok) { ruSay(await errorOf(res), true); return false; }
        const d = await res.json();
        if (gen !== authGen) return false;
        ruApply(d);
        return true;
      }
      ruSay(t('unavailable'), true);
      return false;
    } catch { if (gen === authGen) ruSay(t('noConn'), true); return false; } finally { if (gen === authGen) { ru.busy = false; ruPaintBusy(); } }
  }
  function ruPaintBusy() {
    els.ruDlg.classList.toggle('busy', ru.busy);
    for (const e of els.ruDlg.querySelectorAll('.ru-lock')) e.disabled = ru.busy;
    if (ru.draft) ruPaintSave();
  }
  async function ruTurn(r, on, mine) {
    // The box is off while it is saved, and loses the focus.
    const a = document.activeElement, key = els.ruDlg.contains(a) ? a.dataset.key : null;
    ruSay('');
    if (mine) {
      if (await ruMutate((all) => all.map((x) => (x.id === r.id ? { ...x, enabled: on } : x))) && ru.draft && ru.draft.id === r.id) {
        // The switch is saved apart from what is being changed in the editor.
        ru.draft.enabled = on;
        ru.base = JSON.stringify({ ...JSON.parse(ru.base), enabled: on ? undefined : false });
      }
    } else if (!ru.busy) {
      const gen = authGen;
      ru.busy = true;
      ruPaintBusy();
      try {
        const res = await postJson('/api/rules/switch', JSON.stringify({ id: r.id, enabled: on }));
        if (gen !== authGen || res.status === 401) return;
        const d = res.ok ? await res.json() : null, bad = d ? '' : await errorOf(res);
        if (gen !== authGen) return;
        if (d) ruApply(d); else ruSay(bad, true);
      } catch { if (gen === authGen) ruSay(t('noConn'), true); } finally { if (gen === authGen) { ru.busy = false; ruPaintBusy(); } }
    }
    renderRu();
    const b = key && document.activeElement === document.body && [...els.ruList.querySelectorAll('[data-key]')].find((x) => x.dataset.key === key);
    if (b) b.focus({ preventScroll: true });
  }

  // ----- The dialog -----

  async function ruOpen() {
    if (els.ruDlg.open) return;
    closePop();
    setMenu(false);
    ru.msg = null;
    els.ruDlg.showModal();
    // The menus and the toast must sit in the dialog (the top layer) to be seen over it.
    els.ruDlg.append(els.pop, els.toast);
    renderRu();
    await ruFetch();
    renderRu();
  }
  const ruAskDiscard = () => confirmDlg(() => [t('mkDiscardTitle'), t('mkDiscardText'), t('mkDiscard')]);
  async function ruClose() {
    if (ruDirty() && !(await ruAskDiscard())) return;
    ruEdit(null);
    if (els.ruDlg.open) els.ruDlg.close();
  }
  els.ruDlg.addEventListener('close', () => { closePop(); document.body.append(els.pop, els.toast); });
  els.ruDlg.addEventListener('cancel', (e) => {
    e.preventDefault();
    if (!els.pop.hidden) { closePop(); return; }
    ruClose();
  });
  els.ruX.addEventListener('click', ruClose);
  els.fiRules.addEventListener('click', ruOpen);
  function ruReset() {
    clearTimeout(ru.typing);
    if (els.ruDlg.open) els.ruDlg.close();
    Object.assign(ru, { loaded: false, busy: false, reading: false, state: null, builtin: [], words: new Map(), switches: {}, mine: [], q: '', on: null, level: null, shown: [RU_PAGE, RU_PAGE],
      sel: null, draft: null, base: '', fault: '', msg: null });
    els.ruQ.value = '';
    els.ruList.replaceChildren();
    els.ruEd.replaceChildren();
  }

  // ----- The list -----

  // The rule in short: what it looks by.
  function ruGist(r, mine) {
    const words = (k) => `${k}: ${r[k].join(', ')}`;
    if (mine && r.based_on) return [r.based_on, ...RU_WORDS.filter((k) => Array.isArray(r[k])).map(words)].join(' · ');
    if (r.regex) return 'regex: ' + r.regex;
    if (mine) return `${t('ruleContains')}: ${r.contains || ''}`;
    const k = ['fields', 'objects', 'name_contains', 'headers'].find((x) => Array.isArray(r[x]));
    return k ? words(k) : (r.conditions || []).join('; ');
  }
  // By the title, the id and all that is in the rule: "stripe", "HS-13", "username".
  function ruFound(rules) {
    const q = ru.q.trim().toLowerCase();
    return q ? rules.filter((r) => Object.values(r).some((v) => (Array.isArray(v) ? v.join(', ') : String(v)).toLowerCase().includes(q))) : rules;
  }
  // Those the chips leave, in the chosen order. One's own have no numbers: they stay as added.
  function ruChosen(rules, mine) {
    const out = ruFound(rules).filter((r) => (ru.on == null || ruOn(r, mine) === ru.on) && (ru.level == null || r.level === ru.level));
    if (ru.sort === 'name') out.sort((a, b) => String(a.title).localeCompare(String(b.title), LOCALE));
    if (ru.sort === 'level') { const at = ['high', 'medium', 'low']; out.sort((a, b) => at.indexOf(a.level) - at.indexOf(b.level)); }
    return out;
  }
  function renderRu() {
    if (!els.ruDlg.open) return;
    els.ruX.title = t('close');
    els.ruX.setAttribute('aria-label', t('close'));
    els.ruMore.title = `${t('rulesImport')} · ${t('rulesExport')}`;
    els.ruMore.setAttribute('aria-label', els.ruMore.title);
    renderRuList();
    renderRuEd();
    ruPaintBusy();
  }
  // Another choice of rules starts from its first page.
  function ruChoose(fn) { fn(); ru.shown = [RU_PAGE, RU_PAGE]; els.ruList.scrollTop = 0; renderRuList(); }
  function renderRuList() {
    if (!ru.loaded) { els.ruChips.replaceChildren(); els.ruList.replaceChildren(h('div', 'mk-empty', ru.msg ? ru.msg.text : t('loading'))); return; }
    const found = [...ruFound(ru.mine).map((r) => ruOn(r, true)), ...ruFound(ru.builtin).map((r) => ruOn(r, false))], on = found.filter(Boolean).length;
    paintChips(els.ruChips, [['all', t('allHostsN', { n: num(found.length) })], ['on', t('rulesOnN', { n: num(on) })], ['off', t('rulesOffN', { n: num(found.length - on) })],
      ...['high', 'medium', 'low'].map((l) => [l, t(RU_LEVELS[l].name)])],
    (k) => (k === 'all' ? ru.on == null : k === 'on' ? ru.on === true : k === 'off' ? ru.on === false : ru.level === k),
    (k) => ruChoose(() => { if (k === 'all') ru.on = null; else if (k === 'on' || k === 'off') ru.on = ru.on === (k === 'on') ? null : k === 'on'; else ru.level = ru.level === k ? null : k; }));
    const asked = !!ru.q.trim() || ru.on != null || ru.level != null;
    const mine = ruChosen(ru.mine, true), builtin = ruChosen(ru.builtin, false), kids = [];
    const head = (title, all, left, own) => {
      const e = h('div', 'ru-h', title);
      e.append(h('span', null, asked ? t('rulesShown', { n: num(left), all: num(all.length) }) : t('rulesCount', { on: num(all.filter((r) => ruOn(r, own)).length), n: num(all.length) })));
      return e;
    };
    const page = (rules, own) => {
      const i = own ? 0 : 1;
      kids.push(...rules.slice(0, ru.shown[i]).map((r) => ruRow(r, own)));
      if (rules.length > ru.shown[i]) kids.push(btn(t('rulesMoreN', { n: num(rules.length - ru.shown[i]) }), 'fi-more', () => { ru.shown[i] += RU_PAGE; renderRuList(); }));
    };
    if (asked && !mine.length && !builtin.length) kids.push(h('div', 'mk-empty', t('noMatches')));
    if (mine.length) kids.push(head(t('rulesMine'), ru.mine, mine.length, true));
    if (!ru.mine.length && !asked) kids.push(h('div', 'ru-note', t('rulesNoneText')));
    page(mine, true);
    if (builtin.length) kids.push(head(t('rulesBuiltin'), ru.builtin, builtin.length, false));
    if (!asked) kids.push(h('div', 'ru-note', t('rulesBuiltinNote')));
    page(builtin, false);
    repaint(els.ruList, kids);
  }
  function ruRow(r, mine) {
    const on = ruOn(r, mine), row = h('div', 'mk-row' + (ru.sel === r.id ? ' on' : '') + (on ? '' : ' off'));
    const cb = h('input', 'ru-lock');
    cb.type = 'checkbox';
    cb.checked = on;
    cb.disabled = ru.busy;
    cb.dataset.key = 'c' + r.id;
    cb.setAttribute('aria-label', vis(r.title));
    cb.addEventListener('change', () => ruTurn(r, cb.checked, mine));
    const main = h('button', 'mk-rmain');
    main.type = 'button';
    main.dataset.key = 'm' + r.id;
    const one = h('span', 'mk-r1 ru-r1');
    one.append(h('span', 'mk-rn', vis(r.title)), ruBadge(r.level));
    const gist = vis(ruGist(r, mine));
    const two = h('span', 'mk-r2', mine ? gist : `${r.id} · ${gist}`);
    two.title = gist.slice(0, 600);
    main.append(one, two);
    main.addEventListener('click', () => ruPick(r.id));
    row.append(cb, main);
    return row;
  }
  async function ruPick(id) {
    if (id === ru.sel && id) return;
    if (ruDirty() && !(await ruAskDiscard())) return;
    ruSay('');
    ruEdit(id, ruMine(id));
    renderRu();
    ruTop();
  }
  els.ruQ.addEventListener('input', () => ruChoose(() => { ru.q = els.ruQ.value; }));
  els.ruNew.addEventListener('click', async () => {
    if (ruDirty() && !(await ruAskDiscard())) return;
    ruSay('');
    ruEdit('', { level: 'medium', unproven: true });
    renderRu();
    ruFocus();
  });
  els.ruSort.addEventListener('click', (e) => {
    e.stopPropagation();
    if (pop.anchor === els.ruSort) { closePop(); return; }
    const r = els.ruSort.getBoundingClientRect();
    openPop([['id', 'rulesSortId'], ['name', 'rulesSortName'], ['level', 'rulesSortLevel']].map(([v, key]) => (
      { radio: true, label: t(key), checked: ru.sort === v, onClick: () => ruChoose(() => { ru.sort = v; }) })), r.right - 200, r.bottom + 4, els.ruSort);
  });
  els.ruMore.addEventListener('click', (e) => {
    e.stopPropagation();
    if (pop.anchor === els.ruMore) { closePop(); return; }
    const r = els.ruMore.getBoundingClientRect();
    openPop([
      { label: t('rulesImport'), icon: 'plus', onClick: ruImport },
      { label: t('rulesExport'), icon: 'down', disabled: !ru.mine.length, onClick: () => saveBlob(new Blob([JSON.stringify(ru.mine)], { type: 'application/json' }), 'httpsapsan-rules.json') },
    ], r.right - 200, r.bottom + 4, els.ruMore);
  });
  function ruImport() {
    pickFiles(false, async (files) => {
      let add;
      try {
        if (files[0].size > 4 << 20) throw new Error();
        add = JSON.parse(await files[0].text());
        if (!Array.isArray(add) || !add.every((r) => r && typeof r === 'object' && typeof r.id === 'string')) throw new Error();
      } catch { toast(t('rulesBadFile'), true); return; }
      let n = 0;
      ru.msg = null;
      const ok = await ruMutate((all) => {
        const have = new Set(all.map((r) => r.id)), fresh = add.filter((r) => !have.has(r.id));
        n = fresh.length;
        return [...all, ...fresh];
      });
      renderRu();
      if (ok) toast(n ? plural('rulesImported', n) : t('rulesNoNew'));
      else if (ru.msg) toast(ru.msg.text, true);
    });
  }

  // ----- The editor -----

  // The editor's copy of a rule. id '' is a new one, r its first fields; a built-in rule has no copy.
  function ruEdit(id, r) {
    clearTimeout(ru.typing);
    ru.sel = id;
    ru.fault = '';
    ru.draft = null;
    ru.base = '';
    if (!r || id == null) return;
    const base = r.based_on ? ruBuiltin(r.based_on) || { id: r.based_on } : null;
    ru.draft = { id, title: r.title || '', level: r.level || 'medium', unproven: r.unproven !== false, why: r.why || '', fix: r.fix || '', host: r.host || '', method: r.method || '',
      isRegex: !!r.regex, pattern: r.regex || r.contains || '', ignoreCase: r.ignore_case === true, places: new Set(r.places || []), enabled: r.enabled !== false, based: base,
      words: base ? Object.fromEntries((ru.words.get(base.id) || []).map((k) => [k, (r[k] || base[k]).join(', ')])) : {} };
    ru.base = JSON.stringify(ruRule(ru.draft));
  }
  // The rule as it is saved.
  function ruRule(d) {
    const s = (v) => v.trim(), out = { id: d.id, title: s(d.title), level: d.level, unproven: d.unproven };
    for (const k of ['why', 'fix', 'host']) if (s(d[k])) out[k] = s(d[k]);
    if (s(d.method)) out.method = s(d.method).toUpperCase();
    if (d.based) {
      out.based_on = d.based.id;
      for (const [k, v] of Object.entries(d.words)) {
        // The same words as in the built-in rule are not written: then its own go on, with what later versions add.
        const words = v.split(/[,\n]/).map((w) => w.trim()).filter(Boolean);
        if (words.length && words.join() !== d.based[k].join()) out[k] = words;
      }
    } else Object.assign(out, { places: RU_PLACES.map(([p]) => p).filter((p) => d.places.has(p)), [d.isRegex ? 'regex' : 'contains']: d.pattern, ignore_case: d.ignoreCase });
    if (!d.enabled) out.enabled = false;
    return out;
  }
  const ruDirty = () => !!ru.draft && JSON.stringify(ruRule(ru.draft)) !== ru.base;
  // The start of one's own rule from a built-in one: its pattern where that is all there is to it, else its check.
  const ruOwnFrom = (r) => (r.regex && !r.conditions && !r.headers ? { title: r.title, level: r.level, regex: r.regex, places: r.places } : { title: r.title, level: r.level, based_on: r.id });
  function ruCopy(r) {
    ruSay('');
    // What was changed in the editor goes on in the copy, and is asked about before it is lost.
    const dirty = ruDirty();
    ruEdit('', { ...r, enabled: true });
    if (dirty) ru.base = '';
    renderRu();
    ruFocus();
  }
  // The part of the editor that scrolls is made anew with its scroll: another rule starts from the top.
  function ruTop() { if (els.ruEd.firstElementChild) els.ruEd.firstElementChild.scrollTop = 0; }
  function ruFocus() { const i = els.ruEd.querySelector('input'); if (i) i.focus(); ruTop(); }
  // A mistake in a regex in the user's language, with its place.
  function ruFault(f) {
    const key = { GroupUnclosed: 1, GroupUnopened: 1, ClassUnclosed: 1, NothingToRepeat: 1, LookAround: 1, BackReference: 1, Escape: 1, TooBig: 1 }[f.kind] ? 'regex' + f.kind : '';
    const what = key ? t(key) : f.kind === 'Regex' ? t('regexBad', { reason: vis(f.reason) }) : vis(f.reason);
    return f.at == null ? what : t('regexAt', { what, n: num(f.at) });
  }
  // What is wrong with a rule by the core, or null; undefined when it could not be asked.
  async function ruCheck(rule) {
    const gen = authGen;
    try {
      const res = await postJson('/api/rules/check', JSON.stringify({ rule }));
      if (gen !== authGen || res.status === 401) return undefined;
      if (res.ok) return (await res.json()).fault;
      ruSay(await errorOf(res), true);
    } catch { if (gen === authGen) ruSay(t('noConn'), true); }
    return undefined;
  }
  // Checked a moment after the last letter: half a regex is a mistake while it is being typed.
  function ruTyped() {
    clearTimeout(ru.typing);
    ru.typing = setTimeout(async () => {
      const d = ru.draft;
      if (!d) return;
      const pattern = d.pattern;
      const f = d.isRegex && pattern ? await ruCheck({ id: 'r', title: 'r', level: 'low', regex: pattern }) : null;
      if (ru.draft !== d || d.pattern !== pattern || f === undefined) return;
      ru.fault = f ? ruFault(f) : '';
      ruPaintFault();
    }, ru.fault ? 200 : 700);
  }
  function ruPaintFault() {
    const e = els.ruEd.querySelector('.ru-fault');
    if (!e) return;
    e.textContent = ru.fault;
    e.hidden = !ru.fault;
    const i = els.ruEd.querySelector('.ru-pattern');
    i.classList.toggle('invalid', !!ru.fault);
    i.setAttribute('aria-invalid', String(!!ru.fault));
  }
  // The rule as the phone has it with what was changed in the editor: the rest of it may have been
  // changed on the phone meanwhile. The two kinds of a pattern go together.
  function ruMerge(now, from, to) {
    const out = { ...now }, same = (k) => JSON.stringify(from[k]) === JSON.stringify(to[k]);
    for (const ks of [['contains', 'regex'], ...Object.keys({ ...from, ...to }).filter((k) => k !== 'contains' && k !== 'regex').map((k) => [k])]) {
      if (!ks.every(same)) for (const k of ks) if (k in to) out[k] = to[k]; else delete out[k];
    }
    return out;
  }
  async function ruSave() {
    const d = ru.draft;
    if (!d || ru.busy) return;
    if (!d.title.trim() || (!d.based && !d.pattern)) { ruSay(t(d.based ? 'ruleNeedsTitle' : 'ruleNeedsPattern'), true); return; }
    ruSay('');
    const rule = ruRule(d);
    if (!rule.id) rule.id = 'r' + Date.now() * 1000;
    const f = await ruCheck(rule);
    if (f === undefined || ru.draft !== d) return;
    // With a mistake the editor stays with all that was typed.
    if (f) {
      if (f.kind === 'Rule') ruSay(vis(f.reason), true);
      else { ru.fault = ruFault(f); ruPaintFault(); els.ruEd.querySelector('.ru-pattern').focus(); }
      return;
    }
    const from = ru.base ? JSON.parse(ru.base) : {};
    const ok = await ruMutate((all) => {
      const i = all.findIndex((x) => x.id === rule.id);
      if (i < 0) return [...all, rule];
      all[i] = ruMerge(all[i], from, rule);
      return all;
    });
    if (!ok) return;
    // What was typed while it was being saved stays in the editor.
    if (ru.draft === d) {
      if (JSON.stringify(ruRule({ ...d, id: rule.id })) === JSON.stringify(rule)) ruEdit(rule.id, ruMine(rule.id));
      else { d.id = ru.sel = rule.id; ru.base = JSON.stringify(rule); }
    }
    ru.msg = { text: t('mkSaved'), bad: false };
    renderRu();
  }
  async function ruDelete() {
    const d = ru.draft;
    if (!d || !d.id) return;
    const r = ruMine(d.id);
    if (!(await confirmDlg(() => [t('mkDelTitle'), vis(r ? r.title : d.title), t('ruleDelete')]))) return;
    if (!(await ruMutate((all) => all.filter((x) => x.id !== d.id)))) return;
    ruEdit(null);
    renderRu();
    toast(t('ruleDeleted'));
  }

  function renderRuEd() {
    const scroll = els.ruEd.firstElementChild ? els.ruEd.firstElementChild.scrollTop : 0;
    const d = ru.draft, r = !d && ru.sel ? ruBuiltin(ru.sel) : null;
    if (!d && !r) {
      const e = h('div', 'det-empty');
      e.append(h('div', 'mk-msg'));
      els.ruEd.replaceChildren(e);
      ruPaintMsg();
      return;
    }
    const a = document.activeElement, key = els.ruEd.contains(a) ? a.dataset.key : null;
    const sel = key && typeof a.selectionStart === 'number' ? [a.selectionStart, a.selectionEnd] : null;
    const box = h('div', 'mk-scroll'), foot = h('div', 'mk-foot');
    foot.append(h('span', 'mk-msg'));
    if (r) ruView(box, foot, r); else ruForm(box, foot, d);
    els.ruEd.replaceChildren(box, foot);
    box.scrollTop = scroll;
    ruPaintMsg();
    if (d) { ruPaintFault(); ruPaintSave(); }
    if (key) { const b = [...els.ruEd.querySelectorAll('[data-key]')].find((x) => x.dataset.key === key); if (b) { b.focus({ preventScroll: true }); if (sel) b.setSelectionRange(...sel); } }
  }
  // A built-in rule as it is written, read only.
  function ruView(box, foot, r) {
    const m = h('div', 'info-m');
    m.style.marginTop = '-4px';
    m.append(ruBadge(r.level), h('span', null, r.id));
    box.append(h('div', 'ru-t', vis(r.title)), m);
    if (r.level === 'low') box.append(h('div', 'dlg-hint', t('ruleNotReported')));
    // As it is in the file, what it is about first: the phone gives the fields by the alphabet.
    const text = JSON.stringify(Object.assign({}, ...['id', 'rule', 'title', 'level', 'places', 'subject'].map((k) => (k in r ? { [k]: r[k] } : {})), r), null, 2);
    box.append(h('pre', 'ru-json', visLines(text)));
    foot.append(btn(t('copyIt'), 'ghost', () => copyText(text), 'copy'), btn(t('ruleMakeOwn'), 'primary', () => ruCopy(ruOwnFrom(r)), 'plus'));
  }
  function ruPaintSave() {
    const b = els.ruEd.querySelector('.ru-save'), n = els.ruEd.querySelector('.ru-revert');
    if (!b) return;
    const dirty = ruDirty();
    b.disabled = ru.busy || (!dirty && ru.sel !== '');
    n.hidden = !dirty || ru.sel === '';
  }
  function ruForm(box, foot, d) {
    const text = (k, label, ph, lines) => {
      const e = h(lines ? 'textarea' : 'input', 'input' + (lines ? ' ru-dlg-ta' : ''));
      if (!lines) e.type = 'text';
      else e.rows = lines;
      e.spellcheck = k === 'why' || k === 'fix';
      e.autocomplete = 'off';
      e.value = d[k];
      e.dataset.key = k;
      if (ph) e.placeholder = ph;
      e.addEventListener('input', () => { d[k] = e.value; ruSay(''); ruPaintSave(); });
      return mkFld(label, e);
    };
    const pick = (label, values, cur, set) => {
      const f = h('div', 'mk-f'), seg = mkSeg(values, cur, label, (v) => { set(v); renderRuEd(); });
      seg.setAttribute('aria-label', label);
      [...seg.children].forEach((b, i) => { b.dataset.key = label + i; });
      f.append(h('span', 'mk-l', label), seg);
      return f;
    };
    // Both would find the same: that is said, with a way out.
    const twin = d.id && d.enabled ? ru.builtin.find((b) => (d.based ? b.id === d.based.id : d.isRegex && b.regex === d.pattern)) : null;
    if (twin && ruOn(twin, false)) {
      const w = h('div', 'ru-warn', t('ruleBuiltinOn', { id: twin.id }));
      w.append(btn(t('ruleTurnOff'), 'sm ru-lock', () => ruTurn(twin, false, false)));
      box.append(w);
    }
    box.append(text('title', t('ruleTitleLabel')));
    box.append(pick(t('ruleLevel'), ['low', 'medium', 'high'].map((l) => [l, t(RU_LEVELS[l].name)]), d.level, (v) => { d.level = v; }));
    if (d.based) {
      const f = h('div', 'mk-f');
      f.append(h('span', 'mk-l', t('ruleBasedOn', { id: vis(d.based.id) })), h('span', 'mk-hint', t('ruleBasedOnText')));
      if (Array.isArray(d.based.conditions)) { const l = h('ul', 'ru-c'); l.append(...d.based.conditions.map((c) => h('li', null, vis(c)))); f.append(l); }
      box.append(f);
      for (const k of Object.keys(d.words)) {
        const e = h('textarea', 'input ru-dlg-ta mono');
        e.rows = 2;
        e.spellcheck = false;
        e.value = d.words[k];
        e.dataset.key = 'w' + k;
        e.addEventListener('input', () => { d.words[k] = e.value; ruSay(''); ruPaintSave(); });
        box.append(mkFld(k, e, t('ruleWordsHint')));
      }
    } else {
      box.append(pick(t('rulePatternKind'), [[false, t('ruleContains')], [true, t('ruleRegex')]], d.isRegex, (v) => { d.isRegex = v; ru.fault = ''; ruTyped(); }));
      const e = h('textarea', 'input ru-dlg-ta mono ru-pattern');
      e.rows = 2;
      e.spellcheck = false;
      e.value = d.pattern;
      e.dataset.key = 'pattern';
      // A line break is no part of a pattern.
      e.addEventListener('input', () => { d.pattern = e.value.replace(/[\r\n]+/g, ''); if (d.pattern !== e.value) e.value = d.pattern; ruSay(''); ruPaintSave(); ruTyped(); });
      const f = mkFld(t(d.isRegex ? 'ruleRegex' : 'ruleContains'), e), bad = h('span', 'mk-hint bad ru-fault');
      bad.setAttribute('role', 'alert');
      f.append(bad);
      box.append(f);
      const check = (label, on, set, k) => {
        const l = h('label', 'check'), i = h('input');
        i.type = 'checkbox';
        i.checked = on;
        i.dataset.key = k;
        i.addEventListener('change', () => { set(i.checked); ruPaintSave(); });
        l.append(i, h('span', null, label));
        return l;
      };
      box.append(check(t('ruleIgnoreCase'), d.ignoreCase, (v) => { d.ignoreCase = v; }, 'case'));
      const w = h('div', 'mk-f'), places = h('div', 'ru-places');
      places.append(...RU_PLACES.map(([p, label]) => check(t(label), d.places.has(p), (v) => { if (v) d.places.add(p); else d.places.delete(p); }, p)));
      w.append(h('span', 'mk-l', t('ruleWhere')), places, h('span', 'mk-hint', t('ruleWhereHint')));
      box.append(w);
    }
    const grid = h('div', 'mk-grid');
    grid.append(text('host', t('ruleHost'), '*.example.com'), text('method', t('ruleMethod'), 'GET / POST'));
    box.append(grid, text('why', t('ruleWhyLabel'), '', 2), text('fix', t('ruleFixLabel'), '', 2));
    if (d.id) foot.append(btn(t('ruleDelete'), 'ghost mk-del ru-lock', ruDelete, 'trash'), btn(t('ruleMakeOwn'), 'ghost', () => ruCopy(ruRule(d)), 'clone'));
    foot.append(btn(t('mkRevert'), 'ghost ru-revert', () => { ruSay(''); ruEdit(d.id, ruMine(d.id)); renderRu(); }), btn(t('mkSave'), 'primary ru-save', ruSave));
  }

  // ---------- The rail and the panel ----------

  const VIEWS = { traffic: 'vTraffic', held: 'held', colls: 'vColls', finds: 'vFinds', steps: 'vSteps', drafts: 'vDrafts' };
  let view = 'traffic', part = 'list';
  function setView(v, focus) {
    view = v;
    for (const b of els.rail.querySelectorAll('[data-view]')) b.setAttribute('aria-pressed', String(b.dataset.view === v));
    for (const [k, id] of Object.entries(VIEWS)) els[id].hidden = k !== v;
    if (v === 'traffic') { scheduleRows(); scheduleTree(); }
    else if (v === 'held') renderIc();
    else if (v === 'drafts') renderDraftList();
    else if (v === 'finds') renderFinds();
    else if (v === 'steps') renderSteps();
    else { renderColls(); if (!co.loaded) coLoad(); }
    renderHeldCard();
    if (focus && v === 'traffic') els.scroller.focus({ preventScroll: true });
  }
  els.rail.addEventListener('click', (e) => { const b = e.target.closest('[data-view]'); if (b) setView(b.dataset.view); });
  els.heldBar.addEventListener('click', () => setView('held'));
  // The list of requests, or the same traffic by app, host and endpoint.
  function setPart(p) {
    part = p;
    const apps = tree.open = p === 'apps';
    for (const b of els.trafficSeg.children) b.setAttribute('aria-pressed', String(b.dataset.part === p));
    els.treePane.hidden = !apps;
    els.listPane.hidden = p !== 'list';
    if (apps) { tree.struct = true; scheduleTree(); } else scheduleRows();
  }
  els.trafficSeg.addEventListener('click', (e) => { const b = e.target.closest('[data-part]'); if (b) setPart(b.dataset.part); });

  // ---------- Selection, delete, clear ----------
  //
  // Ctrl/Cmd+click picks rows, Shift+click a range. Deleting and clearing act on the phone's
  // store: what goes here goes there too.

  function selectionOr(id) {
    if (st.sel.size && (id == null || st.sel.has(id))) return Array.from(st.sel).filter((x) => st.byId.has(x)).sort((a, b) => a - b);
    return id != null && st.byId.has(id) ? [id] : [];
  }
  function clearSel() {
    if (!st.sel.size) return;
    st.sel.clear();
    for (const r of pool) r._it = null;
    renderRows();
    updateCounts();
  }
  // Ask before something that cannot be undone; Cancel has the focus, so Enter does not confirm.
  // texts() gives [title, text, button]: called again when the language changes meanwhile.
  const cf = { texts: null, live: false };
  function confirmDlg(texts) {
    return new Promise((resolve) => {
      const d = els.cfDlg;
      cf.texts = () => {
        const [title, text, okLabel] = texts();
        els.cfTitle.textContent = title;
        els.cfText.textContent = text;
        els.cfOk.textContent = okLabel;
      };
      cf.texts();
      let done = false;
      const finish = (v) => { if (done) return; done = true; cf.texts = null; els.cfOk.onclick = els.cfCancel.onclick = null; d.removeEventListener('close', onClose); if (d.open) d.close(); resolve(v); };
      const onClose = () => finish(false);
      d.addEventListener('close', onClose);
      els.cfOk.onclick = () => finish(true);
      els.cfCancel.onclick = () => finish(false);
      closePop();
      setMenu(false);
      d.showModal();
      els.cfCancel.focus();
    });
  }
  function unavailableOr(res, key) {
    return res.status === 404 || res.status === 405 || res.status === 501 ? t('unavailable') : t(key, { n: res.status });
  }
  async function deleteFlows(ids, ask, what) {
    ids = ids.filter((id) => st.byId.has(id));
    if (!ids.length) return;
    if (ids.length > 1 || ask) {
      const n = ids.length;
      const ok = await confirmDlg(() => [t('deleteTitle'), (what ? vis(what) + ': ' : '') + t('deleteConfirm', { n: requestsN(n) }), t('deleteAction')]);
      if (!ok) return;
    }
    await deleteOnPhone(ids);
  }
  // Deletes on the phone in parts, then here at once (/api/changes reports the same ids later).
  // A part that fails stops the rest; what went before it is gone already.
  const DELETE_CHUNK = 1000;
  async function deleteOnPhone(ids) {
    const gen = authGen;
    const done = [];
    let err = null;
    try {
      for (let i = 0; i < ids.length; i += DELETE_CHUNK) {
        const part = ids.slice(i, i + DELETE_CHUNK);
        const res = await postJson('/api/flows/delete', JSON.stringify({ ids: part }));
        if (gen !== authGen || res.status === 401) return;
        if (!res.ok) { err = unavailableOr(res, 'deleteFailed'); break; }
        done.push(...part);
      }
    } catch {
      if (gen !== authGen) return;
      err = t('noConn');
    }
    if (done.length) {
      const curIdx = st.cursor != null ? indexOfId(st.cursor) : -1;
      const removed = new Set();
      for (const id of done) { if (removeFlow(id)) removed.add(id); st.sel.delete(id); }
      onFlowsChanged(false, null, removed);
      if (st.cursor != null && removed.has(st.cursor)) {
        st.cursor = null;
        for (let i = Math.min(curIdx, st.items.length - 1); i >= 0; i--) if (st.items[i].id != null) { st.cursor = st.items[i].id; break; }
        renderRows();
      }
    }
    if (err) toast(err, true);
    else toast(done.length === 1 ? t('deleted') : t('deletedN', { n: requestsN(done.length) }));
  }

  // The trash button: with any filter on (tree node, search, chips, the app list) it deletes the
  // requests shown, pinned ones aside; with none, it clears everything but the pinned.
  const shownDeletable = () => st.items.filter((it) => it.id != null && !it.pinned).map((it) => it.id).sort((a, b) => a - b);
  const shownPhrase = (n) => plural('shownRequestsN', n);
  function updateClearBtn() {
    const b = els.clearBtn;
    let label;
    if (filtering()) {
      const n = shownDeletable().length;
      label = t('deleteShown', { n: num(n) });
      b.disabled = n === 0;
    } else {
      label = t('clearBtn');
      b.disabled = st.byId.size === 0;
    }
    b.title = label;
    b.setAttribute('aria-label', label);
    // The count in an open dialog follows the list too.
    if (cf.live && els.cfDlg.open && cf.texts) cf.texts();
  }
  async function clearOrDeleteShown() {
    if (!filtering()) { clearAll(); return; }
    if (!shownDeletable().length) return;
    cf.live = true;
    const ok = await confirmDlg(() => [t('deleteShownQ', { n: shownPhrase(shownDeletable().length) }), t('clearConfirm'), t('deleteAction')]);
    cf.live = false;
    // What is shown when the user confirms is what goes.
    const ids = shownDeletable();
    if (!ok || !ids.length) return;
    await deleteOnPhone(ids);
  }
  async function clearAll() {
    const ok = await confirmDlg(() => [t('clearTitle'), t('clearConfirm'), t('clearAction')]);
    if (!ok) return;
    const gen = authGen;
    try {
      const res = await postJson('/api/clear', '{}');
      if (gen !== authGen || res.status === 401) return;
      if (!res.ok) { toast(unavailableOr(res, 'clearFailed'), true); return; }
      // The phone keeps pinned requests and starts a new epoch: the list follows at once, the next
      // poll brings the new epoch.
      const keep = Array.from(st.byId.values()).filter((f) => f.pinned);
      st.sel.clear();
      st.cursor = null;
      replaceAll(keep);
      onFlowsChanged(true, null, null);
      toast(t('cleared'));
      schedule(0);
    } catch {
      if (gen === authGen) toast(t('noConn'), true);
    }
  }
  els.clearBtn.addEventListener('click', clearOrDeleteShown);

  els.scroller.addEventListener('contextmenu', (e) => {
    const r = e.target.closest('.row');
    if (!r || r._i == null) return;
    const it = st.items[r._i];
    if (!it || it.id == null) return;
    e.preventDefault();
    if (!st.sel.has(it.id)) { clearSel(); st.cursor = it.id; renderRows(); }
    const ids = selectionOr(it.id);
    const one = ids.length === 1 ? flowOf(ids[0]) : null;
    const items = [];
    if (one) {
      items.push({ label: t('openSent'), onClick: () => openDetail(one.id) });
      if (one._http) items.push({ label: t('copyCurl'), icon: 'term', onClick: () => copyCurl(one.id) });
      if (one._http && one.protocol !== 'WebSocket') {
        const answered = typeof one.status === 'number';
        items.push({ label: t(answered ? 'mkFromFlow' : 'mkFromReq'), icon: 'clone', disabled: answered && (one.state === 'active' || one.state === 'error'), onClick: () => mkFromFlow(one.id) });
      }
      items.push({ sep: true });
    }
    items.push(
      { label: t('coSaveTo'), icon: 'folder', disabled: !ids.some((id) => { const f = flowOf(id); return f._http && f.protocol !== 'WebSocket'; }), onClick: () => saveFlows(ids) },
      { label: t('exportHar'), icon: 'down', onClick: () => exportHar(ids, ids.length === 1 ? `${ids[0]}-${stamp()}` : null) },
      { label: t('postmanNode'), icon: 'down', onClick: () => openPostman(ids, ids.length, ids.length === 1 ? `${one.method} ${one.path.split('?')[0]}` : () => t('selectedWhat'), one ? `${one.method} ${one._hostKey}` : 'HttpSapsan') },
      { sep: true },
      { label: ids.length === 1 ? t('deleteOne') : t('deleteN', { n: requestsN(ids.length) }), icon: 'trash', danger: true, onClick: () => deleteFlows(ids, false) },
    );
    openPop(items, e.clientX, e.clientY, null);
  });

  // ---------- Splitters ----------

  let panelW = Number(pref.get('panelW', 336)) || 336;
  const panelFits = (w) => Math.round(Math.max(260, Math.min(w, 640, window.innerWidth - 480)));
  // panelW stays as chosen: a narrow window takes from it only for as long as it is narrow.
  function fitPanes() {
    els.panel.style.width = panelFits(panelW) + 'px';
    fitLayout();
  }
  // An edge to drag, or to move with the arrow keys: move(event) while dragging, step(±1) for a
  // key, save() at the end.
  function splitter(el, move, step, save) {
    let dragging = false;
    el.addEventListener('pointerdown', (e) => {
      dragging = true;
      el.setPointerCapture(e.pointerId);
      document.body.classList.add(el.getAttribute('aria-orientation') === 'horizontal' ? 'resizing-v' : 'resizing');
      e.preventDefault();
    });
    el.addEventListener('pointermove', (e) => { if (dragging) move(e); });
    const end = () => {
      if (!dragging) return;
      dragging = false;
      document.body.classList.remove('resizing', 'resizing-v');
      save();
    };
    el.addEventListener('pointerup', end);
    el.addEventListener('pointercancel', end);
    el.addEventListener('keydown', (e) => {
      const d = e.key === 'ArrowLeft' || e.key === 'ArrowUp' ? -1 : e.key === 'ArrowRight' || e.key === 'ArrowDown' ? 1 : 0;
      if (!d) return;
      e.preventDefault();
      step(d);
      save();
    });
  }
  const setPanelW = (w) => { panelW = panelFits(w); fitPanes(); };
  splitter(els.splitter, (e) => setPanelW(e.clientX - els.panel.getBoundingClientRect().left), (d) => setPanelW(panelFits(panelW) + d * 24), () => pref.set('panelW', panelW));
  splitter(els.wSplitter, (e) => {
    const r = els.wSplit.getBoundingClientRect(), dir = fitLayout();
    setSplit(dir, dir === 'row' ? (e.clientX - r.left) / r.width * 100 : (e.clientY - r.top) / r.height * 100, false);
  }, (d) => { const dir = fitLayout(); setSplit(dir, lay[dir] + d * 3, false); }, () => setSplit(fitLayout(), null, true));
  window.addEventListener('resize', fitPanes);
  new ResizeObserver(() => fitLayout()).observe(els.work);

  // ---------- Keyboard ----------

  document.addEventListener('keydown', (e) => {
    if (!els.login.hidden || els.pmDlg.open || els.cfDlg.open || els.mkDlg.open || els.coDlg.open || els.ruDlg.open) return;
    if (els.spDlg.open) { if (big.keys) big.keys(e); return; }
    if (e.key === 'Escape' && !els.pop.hidden) {
      const a = pop.anchor;
      closePop();
      if (a) a.focus();
      return;
    }
    // Ctrl only: Cmd+F and Cmd+D stay the browser's on macOS (the hints say Ctrl).
    if (e.ctrlKey && !e.metaKey && !e.altKey && !e.shiftKey && heldKey(e)) return;
    if (e.key === 'Enter' && (e.ctrlKey || e.metaKey) && !e.altKey) {
      const d = info ? null : activeDraft();
      if (d) { e.preventDefault(); sendDraft(d); }
      return;
    }
    if (e.code === 'KeyS' && (IS_MAC ? e.metaKey && !e.ctrlKey : e.ctrlKey && !e.metaKey) && !e.altKey && !e.shiftKey) {
      const d = info ? null : activeDraft();
      if (d && !d.held && !d.ro) { e.preventDefault(); saveToItem(d); }
      return;
    }
    if (e.altKey || e.ctrlKey || e.metaKey) return;
    const tg = e.target;
    const typing = tg instanceof HTMLInputElement || tg instanceof HTMLTextAreaElement || tg instanceof HTMLSelectElement || tg.isContentEditable;
    if (e.key === 'Escape') {
      if (!els.harMenu.hidden) { setMenu(false); els.harBtn.focus(); } else if (typing) {
        // The browser would empty a search field without an "input" event, and what it filters would stay.
        if (tg.type === 'search' && tg.value) { e.preventDefault(); tg.value = ''; tg.dispatchEvent(new Event('input', { bubbles: true })); }
        tg.blur();
      }
      else if (st.sel.size) clearSel();
      else if (info) showInfo(null);
      else { const d = activeDraft(); if (d && d.preview) closeDraft(d.id); }
      return;
    }
    if (typing || els.work.contains(tg) || els.harMenu.contains(tg) || els.pop.contains(tg) || els.treePane.contains(tg) ||
      els.vColls.contains(tg) || els.held.contains(tg) || els.vDrafts.contains(tg) || els.vFinds.contains(tg) || els.vSteps.contains(tg) || tg === els.splitter) return;
    if (e.key === '/') {
      const q = view === 'colls' && co.list.length ? els.coQ : view === 'traffic' && tree.open ? els.treeQ : els.q;
      e.preventDefault();
      if (q === els.q) { setView('traffic'); setPart('list'); }
      q.focus();
      q.select();
    } else if (view !== 'traffic' || part !== 'list') return;
    else if (e.key === 'ArrowDown' || e.key === 'ArrowUp') { e.preventDefault(); moveCursor(e.key === 'ArrowDown' ? 1 : -1); }
    else if (e.key === 'Enter' && st.cursor != null && tg.tagName !== 'BUTTON') { e.preventDefault(); openDetail(st.cursor); }
    else if (e.key === 'Home') { e.preventDefault(); els.scroller.scrollTop = 0; st.cursor = null; moveCursor(1); }
    else if (e.key === 'End') { e.preventDefault(); st.cursor = null; moveCursor(-1); }
    else if ((e.key === 'Delete' || e.key === 'Backspace') && tg.tagName !== 'BUTTON') {
      const ids = selectionOr(st.cursor);
      if (ids.length) { e.preventDefault(); deleteFlows(ids, false); }
    }
  });

  // Held requests, as in Burp: Ctrl+F forward, Ctrl+D drop, Ctrl+Enter edit and forward. Taken
  // only with the focus in a held draft in the editor, on a held row or in the card; elsewhere (the search
  // box, the tree, the list) the browser's own stay. By the key's place (code), so a Cyrillic
  // layout works too.
  function heldKey(e) {
    const k = e.code === 'KeyF' ? 'f' : e.code === 'KeyD' ? 'd' : e.key === 'Enter' ? 'enter' : '';
    if (!k) return false;
    const inComposer = els.work.contains(document.activeElement);
    const d = inComposer && !info ? activeDraft() : null;
    if (d && d.held) {
      if (d.held.state !== 'held') { if (k === 'enter') e.preventDefault(); return k === 'enter'; }
      e.preventDefault();
      if (k === 'f') heldForward(d, false); else if (k === 'd') heldDrop(d, 'synthetic'); else heldForward(d, true);
      return true;
    }
    const a = document.activeElement;
    const r = a && a.closest ? a.closest('.hrow, .hcard') : null;
    if (!r || !r._x || k === 'enter') return false;
    e.preventDefault();
    icDecide(r._x.hid, k === 'f' ? 'forward' : 'drop', {});
    return true;
  }

  window.addEventListener('pagehide', revokeBlobs);

  // ---------- Language ----------
  //
  // A change of language repaints what is shown with the same render functions, and keeps the
  // state: the open detail (tab, scroll, search), the tree node, filters, drafts, list scroll.

  function setLang(v) {
    if (!LANGS.includes(v)) return;
    langPref = v;
    pref.set('lang', v);
    LANG = langOf(v);
    LOCALE = localeOf(LANG);
    nf = new Intl.NumberFormat(LOCALE);
    pr = new Intl.PluralRules(LOCALE);
    closePop();
    staticTexts();
    loginSay(loginSaid);
    applyTheme();
    paintFilters();
    paintFoldBtn();
    // Names this page gives: requests sent from here, the unknown app, undecrypted connections.
    for (const f of st.byId.values()) if (f._appKey === SENT_KEY) prep(f);
    const walk = (n) => { for (const c of n.list) { nodeTexts(c); walk(c); } };
    walk(tree.root);
    tree.struct = true;
    scheduleTree();
    for (const r of pool) r._it = null;
    refreshList();
    if (st.newAbove) setNewAbove(st.newAbove);
    if (!els.harMenu.hidden) setMenu(true);
    if (det.d) det.tabSig = '';
    const sc = els.reqBody.scrollTop;
    renderWork();
    els.reqBody.scrollTop = sc;
    renderColls();
    if (els.coDlg.open && co.texts) co.texts();
    if (els.cfDlg.open && cf.texts) cf.texts();
    if (els.pmDlg.open && pm.texts) pm.texts();
    renderIc();
    renderMk();
    renderFinds();
    renderSteps();
    renderRu();
  }

  // ---------- Start ----------

  // Drafts left in this tab without a session token cannot belong to a live session.
  if (!sessionToken) { session.clear(); forgetOpenNodes(); }
  paintFoldBtn();
  updateClearBtn();
  fitPanes();
  setView(view);
  paintFilters();
  renderConn();
  els.footHost.textContent = location.host;
  els.footSend.textContent = IS_MAC ? '⌘ Enter' : 'Ctrl Enter';
  renderIc();
  renderWork();
  start();
})();
