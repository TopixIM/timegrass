import assert from 'node:assert/strict';
import { execFileSync, spawnSync } from 'node:child_process';
import { copyFile, mkdir, mkdtemp, rm, symlink } from 'node:fs/promises';
import { join, resolve } from 'node:path';
import { createServer } from 'vite';
import dayjs from 'dayjs';
import weekOfYear from 'dayjs/plugin/weekOfYear.js';

dayjs.extend(weekOfYear);

const binary = process.env.CALCIT_BIN ?? 'calcit';
const run = (...args) => execFileSync(binary, args, { encoding: 'utf8', timeout: 60000 });
const editBinary = process.env.CALCIT_EDIT_BIN ?? binary;
const edit = (...args) => execFileSync(editBinary, args, { encoding: 'utf8', timeout: 60000 });

await mkdir('.calcit', { recursive: true });
const directory = await mkdtemp(resolve('.calcit/title-contract-'));
let moduleServer;
const loadReplayModule = (output, namespace) => moduleServer.ssrLoadModule(join(output, `${namespace}.mjs`));
try {
  // Use the application's existing bundler for browser-only package imports.
  moduleServer = await createServer({
    configFile: false,
    server: { middlewareMode: true, watch: null, hmr: false, ws: false },
    ssr: { noExternal: ['bottom-tip'] },
  });
  const snapshot = join(directory, 'calcit.cirru');
  await copyFile('calcit.cirru', snapshot);
  await copyFile('deps.cirru', join(directory, 'deps.cirru'));
  await mkdir(join(directory, '.calcit'));
  await symlink(resolve('.calcit/modules'), join(directory, '.calcit/modules'), 'dir');

  const { data } = JSON.parse(run(snapshot, 'query', 'def', 'app.comp.overview/comp-title', '--format', 'json'));
  const tests = data.tests.filter(test => test.tags.includes('title-contract'));
  assert.equal(tests.length, 5, 'Replay every existing title contract');
  const sortData = JSON.parse(run(snapshot, 'query', 'def', 'app.comp.overview/task-sort-key', '--format', 'json')).data;
  const sortTests = sortData.tests.filter(test => test.tags.includes('task-sort-contract'));
  assert.equal(sortTests.length, 4, 'Replay timestamp selection, full errors, lazy fallback and ordering');
  const overviewData = JSON.parse(run(snapshot, 'query', 'def', 'app.comp.overview/comp-overview', '--format', 'json')).data;
  const overviewTests = overviewData.tests.filter(test => test.tags.includes('overview-state-contract'));
  assert.equal(overviewTests.length, 3, 'Replay working and pending task state contracts');
  const loginData = JSON.parse(run(snapshot, 'query', 'def', 'app.comp.login/on-submit', '--format', 'json')).data;
  const loginTests = loginData.tests.filter(test => test.tags.includes('login-contract'));
  assert.equal(loginTests.length, 2, 'Replay both attached login/signup contracts');
  const loginInputData = JSON.parse(run(snapshot, 'query', 'def', 'app.comp.login/comp-login', '--format', 'json')).data;
  const loginInputTests = loginInputData.tests.filter(test => test.tags.includes('login-input-contract'));
  assert.equal(loginInputTests.length, 1, 'Replay the mixed-cursor login input tree');
  const loginValueTests = loginInputData.tests.filter(test => test.tags.includes('login-value-contract'));
  assert.equal(loginValueTests.length, 1, 'Replay missing/nil/false/zero/empty input values through both callbacks');
  const loginRequiredTests = loginInputData.tests.filter(test => test.tags.includes('login-required-contract'));
  assert.equal(loginRequiredTests.length, 4, 'Replay required login fields without business defaults');
  const notesData = JSON.parse(run(snapshot, 'query', 'def', 'app.comp.notes-page/comp-notes-page', '--format', 'json')).data;
  const notesRouteTests = notesData.tests.filter(test => test.tags.includes('notes-route-contract'));
  assert.equal(notesRouteTests.length, 3, 'Replay required notes route fields and zero-based months');
  const keydownData = JSON.parse(run(snapshot, 'query', 'def', 'app.comp.overview/comp-global-keydown', '--format', 'json')).data;
  const keydownTests = keydownData.tests.filter(test => test.tags.includes('keydown-contract'));
  assert.equal(keydownTests.length, 1, 'Replay the attached keydown forwarding contract');
  const autoLoginData = JSON.parse(run(snapshot, 'query', 'def', 'app.client/simulate-login!', '--format', 'json')).data;
  const autoLoginTests = autoLoginData.tests.filter(test => test.tags.includes('auto-login-contract'));
  assert.equal(autoLoginTests.length, 1, 'Replay the attached automatic-login return contract');
  // `app.client/dispatch-render-operation!` is a `:open :decode` dynamic-boundary helper covered natively by `calcit test --tag :client`.
  const containerData = JSON.parse(run(snapshot, 'query', 'def', 'app.comp.container/comp-container', '--format', 'json')).data;
  const containerTests = containerData.tests.filter(test => test.tags.includes('container-contract'));
  assert.equal(containerTests.length, 8, 'Replay loaded/offline boundaries, lazy router fallback, missing-field paths and scalar validation order');
  const rewriteTryForJs = (node) => {
    if (!Array.isArray(node)) return node;
    const items = node.map(rewriteTryForJs);
    if (items.length === 3 && items[0] === 'try' && Array.isArray(items[2]) && items[2][0] === 'fn' && Array.isArray(items[2][1]) && items[2][1].length === 1) {
      const errVar = items[2][1][0];
      const handlerBody = items[2].length === 3 ? items[2][2] : ['do', ...items[2].slice(2)];
      const okArm = handlerBody === errVar ? [[':ok', '_'], '|'] : [[':ok', '__try_ok'], '__try_ok'];
      return ['match', ['try-js', items[1]], okArm, [[':err', errVar], handlerBody]];
    }
    if (
      items.length === 4 &&
      items[0] === 'match' &&
      Array.isArray(items[1]) &&
      items[1][0] === 'try-js' &&
      Array.isArray(items[2]) &&
      items[2].length === 2 &&
      Array.isArray(items[2][0]) &&
      items[2][0][0] === ':ok' &&
      items[2][1] === '__try_ok' &&
      Array.isArray(items[3]) &&
      items[3].length === 2 &&
      Array.isArray(items[3][0]) &&
      items[3][0][0] === ':err' &&
      items[3][1] === items[3][0][1]
    ) {
      return ['match', items[1], [[':ok', '_'], '|'], items[3]];
    }
    return items;
  };
  const operations = [
    ['edit', 'def', 'app.client/prepare-host-tests!', '--input-format', 'json-ast', '--code',
      JSON.stringify(['defn', 'prepare-host-tests!', [], ['replay-auto-login-tests!'], ['app.comp.overview/replay-title-tests!'], '&unit'])],
    ['edit', 'schema', 'app.client/prepare-host-tests!', '--input-format', 'cirru', '--code',
      "quote $ Fn (-> Unit) (:features :io :js-ffi :state)"],
    ['edit', 'def', 'app.comp.container/replay-container-tests!', '--input-format', 'json-ast', '--code',
      JSON.stringify(['defn', 'replay-container-tests!', [], ...containerTests.map(test => rewriteTryForJs(test.code)), '&unit'])],
    ['edit', 'schema', 'app.comp.container/replay-container-tests!', '--input-format', 'cirru', '--code',
      "quote $ Fn (-> Unit) (:features :io :js-ffi :state)"],
    ['edit', 'def', 'app.client/replay-auto-login-tests!', '--input-format', 'json-ast', '--code',
      JSON.stringify(['defn', 'replay-auto-login-tests!', [], ...autoLoginTests.map(test => test.code), '&unit'])],
    ['edit', 'schema', 'app.client/replay-auto-login-tests!', '--input-format', 'cirru', '--code',
      "quote $ Fn (-> Unit) (:features :io :js-ffi :state)"],
    ['edit', 'def', 'app.comp.login/replay-login-tests!', '--input-format', 'json-ast', '--code',
      JSON.stringify(['defn', 'replay-login-tests!', [], ...loginTests.map(test => test.code), ...loginInputTests.map(test => test.code), ...loginValueTests.map(test => test.code), ...loginRequiredTests.map(test => test.code), '&unit'])],
    ['edit', 'schema', 'app.comp.login/replay-login-tests!', '--input-format', 'cirru', '--code',
      "quote $ Fn (-> Unit) (:features :io :js-ffi :state)"],
    ['edit', 'def', 'app.comp.notes-page/replay-route-tests!', '--input-format', 'json-ast', '--code',
      JSON.stringify(['defn', 'replay-route-tests!', [], ...notesRouteTests.map(test => test.code), '&unit'])],
    ['edit', 'schema', 'app.comp.notes-page/replay-route-tests!', '--input-format', 'cirru', '--code',
      "quote $ Fn (-> Unit) (:features :io :js-ffi :state)"],
    ['edit', 'def', 'app.comp.overview/replay-title-tests!', '--input-format', 'json-ast', '--code',
      JSON.stringify(['defn', 'replay-title-tests!', [], ...tests.map(test => test.code), ...sortTests.map(test => rewriteTryForJs(test.code)), ...overviewTests.map(test => test.code), ...keydownTests.map(test => test.code), ['app.comp.login/replay-login-tests!'], ['app.comp.notes-page/replay-route-tests!'], ['app.comp.container/replay-container-tests!'], '&unit'])],
    ['edit', 'schema', 'app.comp.overview/replay-title-tests!', '--input-format', 'cirru', '--code',
      "quote $ Fn (-> Unit) (:features :io :js-ffi :state) (:open :reflect)"],
  ];
  const transaction = [snapshot, 'edit', 'transaction', '--code', JSON.stringify(operations), '--format', 'json'];
  const preview = JSON.parse(edit(...transaction, '--dry-run'));
  edit(...transaction, '--expect-revision', preview.scoped_revision);
  const output = join(directory, 'js-out');
  // Compile all replay roots together, then invoke each under its isolated host fixture.
  run(snapshot, '--init-fn', 'app.client/prepare-host-tests!', '--reload-fn', 'app.client/prepare-host-tests!', '--emit-path', output, 'js');
  const overview = await loadReplayModule(output, 'app.comp.overview');
  const login = await loadReplayModule(output, 'app.comp.login');
  const core = await loadReplayModule(output, 'calcit.core');
  assert.doesNotThrow(() => overview.comp_title('Title', core._PCT__$o__$o_(core.Option, core.turn_tag('none')), core._PCT__$o__$o_(core.Option, core.turn_tag('none'))));
  console.log('Title optional-parameter contract passed on freshly generated JavaScript');
  const { event__GT_edn: toRespoEvent } = await loadReplayModule(output, 'respo.util.format');
  const clickEvent = toRespoEvent(new Event('click'));
  const titleEvent = { ...clickEvent, value: 'title-event' };
  const titleDispatch = () => {};
  const titleCalls = [];
  const titleComponent = overview.comp_title('Title', core._PCT__$o__$o_(core.Option, core.turn_tag('none')), core._PCT__$o__$o_(core.Option, core.turn_tag('some'), (event, dispatch) => {
    titleCalls.push([event, dispatch]);
  }));
  const titleTree = core.option_$o_unwrap(titleComponent.tree).fields[0];
  const titleClick = titleTree.event.get(core.turn_tag('click'));
  assert.equal(titleClick(titleEvent, titleDispatch), undefined);
  assert.deepEqual(titleCalls, [[titleEvent, titleDispatch]]);
  // Inspect the generated host callbacks without mounting a browser or writing storage.
  const inputState = core.parse_cirru_edn('{} (:username |existing-user) (:password |existing-password) (:extra |preserved)');
  const inputCursor = core.parse_cirru_edn('[] :login |panel 7');
  const inputStates = core._$n__$M_(core.turn_tag('cursor'), inputCursor, core.turn_tag('data'), inputState,
    core.turn_tag('child'), 'tag-branch', 'child', 'string-branch', 7, 'number-branch');
  // Invalid host callers must not gain get-in's permissive nil-base behavior.
  for (const invalid of [null, undefined, false, 7, 'invalid', core.parse_cirru_edn('[]'), {}]) {
    assert.throws(() => login.comp_login(invalid), /decode-map-as failed.*expected map/);
  }
  for (const cursor of [null, false, 7, 'invalid', core.parse_cirru_edn('{}')]) {
    const invalid = core._$n__$M_(core.turn_tag('cursor'), cursor, core.turn_tag('data'), inputState);
    assert.throws(() => login.comp_login(invalid), /Expected-state-cursor-List/);
  }
  const loginComponent = login.comp_login(inputStates);
  const inputs = [];
  const visit = node => {
    const value = node.fields[0];
    if (node.tag === 'component') {
      const tree = value.tree;
      if (tree.tag === 'some') visit(tree.fields[0]);
      return;
    }
    assert.equal(node.tag, 'element');
    if (value.name === core.turn_tag('input')) inputs.push(value);
    for (const pair of core.listToArray(value.children)) {
      const child = pair.node;
      if (child.tag === 'some') visit(child.fields[0]);
    }
  };
  visit(core.option_$o_unwrap(loginComponent.tree));
  assert.equal(inputs.length, 2);
  for (const [index, field] of ['username', 'password'].entries()) {
    const handler = inputs[index].event.get(core.turn_tag('input'));
    const calls = [];
    assert.equal(handler({ ...clickEvent, value: 'edited-value' }, op => { calls.push(op); }), undefined);
    assert.equal(calls.length, 1);
    assert.equal(calls[0].tag, 'states');
    assert.equal(calls[0].fields[0], inputCursor, 'preserve the original mixed-key cursor');
    const changed = calls[0].fields[1];
    assert.equal(changed.get(core.turn_tag('extra')), 'preserved', 'retain extra fields in the original state Map');
    assert.equal(changed.get(core.turn_tag(field)), 'edited-value');
    const other = field === 'username' ? 'password' : 'username';
    assert.equal(changed.get(core.turn_tag(other)), `existing-${other === 'username' ? 'user' : 'password'}`);
    assert.equal(inputState.get(core.turn_tag(field)), `existing-${field === 'username' ? 'user' : 'password'}`);
    for (const [key, expected] of [[core.turn_tag('child'), 'tag-branch'], ['child', 'string-branch'], [7, 'number-branch']]) {
      assert.equal(inputStates.get(key), expected, 'preserve Tag/String/Number branches in the original tree');
    }
    const failure = new Error(`isolated ${field} dispatch failure`);
    assert.throws(() => handler({ ...clickEvent, value: 'changed' }, () => { throw failure; }), error => error === failure);
  }
  const notes = await loadReplayModule(output, 'app.comp.notes-page');
  const notesStates = core.parse_cirru_edn('{} (:cursor $ [] :notes |panel 7)');
  for (const [field, invalid] of ['year', 'month'].flatMap(field => ['|invalid', 'nil', 'false'].map(invalid => [field, invalid]))) {
    const route = core.parse_cirru_edn(`{} (:year ${field === 'year' ? invalid : '2026'}) (:month ${field === 'month' ? invalid : '0'})`);
    assert.throws(() => notes.comp_notes_page(notesStates, core.parse_cirru_edn('{}'), route),
      error => error.message.includes('decode-map-as failed') && error.message.includes(field));
  }
  const forwardedError = new Error('isolated keydown callback failure');
  const forwardedHandler = () => { throw forwardedError; };
  const keydownComponent = overview.comp_global_keydown(forwardedHandler);
  const keydownNode = core.option_$o_unwrap(keydownComponent.tree);
  assert.equal(keydownNode.tag, 'element');
  const keydownHandler = keydownNode.fields[0].event.get(core.turn_tag('keydown'));
  assert.equal(keydownHandler, forwardedHandler, 'preserve the original typed callback');
  assert.throws(() => keydownHandler(clickEvent, () => {}), error => error === forwardedError);
  const globals = ['window', 'localStorage', 'document', 'Event'].map(name => [name, Object.getOwnPropertyDescriptor(globalThis, name)]);
  const NativeEvent = globalThis.Event;
  class SyntheticDomEvent extends NativeEvent {
    constructor(type, init) {
      super(type, init);
      this.key = '';
      this.code = '';
      this.keyCode = 0;
      this.ctrlKey = false;
      this.metaKey = false;
      this.altKey = false;
      this.shiftKey = false;
    }
  }
  const values = new Map();
  const writes = [];
  const timeline = [];
  let storageError;
  let readError;
  const storage = {
    get length() { return values.size; },
    key(index) { return [...values.keys()][index] ?? null; },
    getItem(key) {
      if (readError) throw readError;
      return values.get(key) ?? null;
    },
    removeItem(key) { values.delete(key); },
    clear() { values.clear(); },
    setItem(key, value) {
      timeline.push('storage');
      if (storageError) throw storageError;
      writes.push([key, value]);
      values.set(key, value);
    },
  };
  try {
    // Never write test credentials into a real browser storage object.
    Object.defineProperty(globalThis, 'Event', { configurable: true, writable: true, value: SyntheticDomEvent });
    Object.defineProperty(globalThis, 'window', { configurable: true, value: { localStorage: storage } });
    Object.defineProperty(globalThis, 'localStorage', { configurable: true, value: storage });
    const isolatedRoot = {};
    Object.defineProperty(globalThis, 'document', { configurable: true, value: {
      querySelector(selector) {
        assert.equal(selector, '.app');
        return isolatedRoot;
      },
    } });
    const client = await loadReplayModule(output, 'app.client');
    client.replay_auto_login_tests_$x_();
    values.set('timegrass', '[] |incomplete-credentials');
    client.replay_auto_login_tests_$x_();
    readError = new Error('isolated storage read denial');
    client.replay_auto_login_tests_$x_();
    readError = undefined;
    values.set('timegrass', '%{}');
    assert.throws(() => core.parse_cirru_edn('%{}'));
    assert.throws(() => client.simulate_login_$x_(), 'malformed EDN must still propagate');
    values.clear();
    assert.equal(writes.length, 0, 'automatic login must not write credentials');
    overview.replay_title_tests_$x_();
    assert.deepEqual(writes, Array.from({ length: 2 }, () => [
      'timegrass', core.format_cirru_edn(core.parse_cirru_edn('[] |type-test-user |type-test-password')),
    ]));
    const handler = login.on_submit('type-test-user', 'type-test-password', false);
    const event = clickEvent;
    timeline.length = 0;
    assert.equal(handler(event, () => { timeline.push('dispatch'); }), undefined);
    assert.deepEqual(timeline, ['dispatch', 'storage']);
    const dispatchError = new Error('isolated dispatch failure');
    timeline.length = 0;
    assert.throws(() => handler(event, () => {
      timeline.push('dispatch');
      throw dispatchError;
    }), error => error === dispatchError);
    assert.deepEqual(timeline, ['dispatch']);
    storageError = new Error('isolated storage failure');
    timeline.length = 0;
    assert.throws(() => handler(event, () => { timeline.push('dispatch'); }), error => error === storageError);
    assert.deepEqual(timeline, ['dispatch', 'storage']);
    Object.defineProperty(globalThis, 'localStorage', {
      configurable: true,
      get() { throw new Error('isolated storage access denial'); },
    });
    login.replay_login_tests_$x_();
    delete globalThis.localStorage;
    delete globalThis.window;
    login.replay_login_tests_$x_();
    assert.equal(writes.length, 3, 'unavailable storage must not write');
  } finally {
    for (const [name, descriptor] of globals) {
      if (descriptor) Object.defineProperty(globalThis, name, descriptor);
      else delete globalThis[name];
    }
  }
  console.log('All 5 title, 4 task-sort, 2 login, 1 login input tree, 1 input-value group, 4 required-login, 3 required-route, 1 keydown, 8 container and automatic-login contracts passed; mixed-cursor input dispatch, extra state fields, forwarding and storage failure semantics preserved.');

  for (const [argument, expectedStatus] of [
    [['Option', ':none'], 0],
    ['false', 1],
    ['nil', 1],
    [['Option', ':some', 'false'], 1],
  ]) {
    edit(snapshot, 'edit', 'def', 'app.comp.overview/run-title-tests!', '--overwrite', '--input-format', 'json-ast', '--code',
      JSON.stringify(['defn', 'run-title-tests!', [],
        ['comp-title', '|Title', ['Option', ':none'], argument],
        '&unit']));
    edit(snapshot, 'edit', 'schema', 'app.comp.overview/run-title-tests!', '--input-format', 'cirru', '--code',
      "quote $ Fn (-> Unit) (:features :io :js-ffi :state)");
    const result = spawnSync(binary, [snapshot,
      '--init-fn', 'app.comp.overview/run-title-tests!',
      '--reload-fn', 'app.comp.overview/run-title-tests!', '--check-only'],
      { encoding: 'utf8', timeout: 60000 });
    assert.ifError(result.error);
    assert.equal(result.status, expectedStatus, `callback contract: ${JSON.stringify(argument)}\n${result.stdout}\n${result.stderr}`);
    if (expectedStatus !== 0) {
      assert.match(result.stdout + result.stderr, /[Tt]ype mismatch|E_DYNAMIC_NOMINAL_ARGUMENT|E_FN_ARG_TYPE_MISMATCH/);
      assert.match(result.stdout + result.stderr, /comp-title/);
    }
  }
  console.log('Title callback contract: None accepted; nil, false and Some(false) rejected');
} finally {
  try {
    await moduleServer?.close();
  } finally {
    await rm(directory, { recursive: true, force: true });
  }
}
