// tools/capped.sh node --test tests/test_implement_slices.mjs
// Run the workflow body with stand-ins for the Claude Workflow host. No model calls.
import assert from 'node:assert/strict'
import { readFileSync } from 'node:fs'
import test from 'node:test'

const source = readFileSync(new URL('../.claude/workflows/implement-slices.js', import.meta.url), 'utf8')
const AsyncFunction = (async () => {}).constructor
const workflow = new AsyncFunction('args', 'agent', 'parallel', 'phase', 'log',
  source.replace('export const meta', 'const meta'))

async function build(first, keys = ['one'], { verifiers = [], ...options } = {}) {
  const args = {
    project: 'test', base: 'main', night: '/scratch', mainTree: '/main',
    codex: '/main/tools/codex-review.sh', suite: 'test', suiteExpect: 'green',
    ...options,
    tracks: [{
      key: 'demo', branch: 'side/demo', worktree: '/work', files: 'example', chain: true, verifiers,
      slices: keys.map(key => ({ key, brief: 'test', class: 'test' })),
    }],
  }
  const calls = []
  const agent = async (_, { label }) => {
    calls.push(label)
    if (label === 'demo:verify:1') return { claim: 'tested', verdict: 'HOLDS', evidence: 'ok' }
    const key = label.split(':')[1]
    return {
      status: 'done', summary: 'ok', wrongPremises: 'none', suite: 'green', diffstat: '1',
      reportFile: '/scratch/report', trailer: 'Test: cover changes',
      codexPasses: ['approve'], codexExit: 0, codexFinalFile: `/scratch/demo/${key}/codex-1.txt`,
      ...(key === 'one' ? first : {}),
    }
  }
  const run = await workflow(args, agent, jobs => Promise.all(jobs.map(job => job())), () => {}, () => {})
  return { ...run, calls }
}

test('a failed review with apparent approval stops the chain', async () => {
  const run = await build({ codexExit: 17 }, ['one', 'two'])
  assert.deepEqual([run.status, run.results[0].slices[0].status, run.notStarted, run.calls],
    ['INCOMPLETE', 'partial', ['demo:two'], ['demo:one']])
})

for (const status of ['blocked', 'partial']) {
  test(`a ${status} last slice leaves the run incomplete`, async () => {
    const run = await build({ status, codexPasses: ['unavailable'], codexExit: 1 })
    assert.equal(run.status, 'INCOMPLETE')
  })
}

for (const [reason, review] of Object.entries({
  'missing exit status': { codexExit: undefined },
  'no verdict': { codexPasses: [] },
  'disputed findings': { codexPasses: ['needs-attention'] },
  'superseded approval': { codexPasses: ['approve', 'needs-attention'], codexFinalFile: '/scratch/demo/one/codex-2.txt' },
  'missing output path': { codexFinalFile: undefined },
  'stale output': { codexFinalFile: '/previous/codex-1.txt' },
  'malformed verdict': { codexPasses: 'approve' },
})) {
  test(`a done report with ${reason} still needs review`, async () => {
    const run = await build(review, ['one', 'two'])
    assert.deepEqual([run.results[0].slices[0].status, run.calls], ['partial', ['demo:one']])
  })
}

test('unavailability ends the attempt even if the report claims a later approval', async () => {
  const run = await build({
    codexPasses: ['unavailable', 'approve'], codexFinalFile: '/scratch/demo/one/codex-2.txt',
  }, ['one', 'two'])
  assert.deepEqual(run.calls, ['demo:one'])
})

test('an approval beyond the configured pass limit cannot finish a slice', async () => {
  const run = await build({
    codexPasses: ['needs-attention', 'approve'], codexFinalFile: '/scratch/demo/one/codex-2.txt',
  }, ['one', 'two'], { maxCodexPasses: 1 })
  assert.deepEqual([run.status, run.calls], ['INCOMPLETE', ['demo:one']])
})

test('a canonical output path works with a trailing slash on the scratch root', async () => {
  const run = await build({}, ['one'], { night: '/scratch/' })
  assert.equal(run.status, 'complete')
})

test('a successful re-review at the pass limit lets dependent work finish', async () => {
  const run = await build({
    codexPasses: ['needs-attention', 'approve'], codexFinalFile: '/scratch/demo/one/codex-2.txt',
  }, ['one', 'two'], { maxCodexPasses: 2 })
  assert.deepEqual([run.status, run.calls], ['complete', ['demo:one', 'demo:two']])
})

test('verification stays pending when a review stops the track', async () => {
  const run = await build({ codexExit: 17 }, ['one', 'two'], { verifiers: ['tested'] })
  assert.deepEqual([run.calls, run.notStarted], [['demo:one'], ['demo:two', 'demo:verify:1']])
})

test('verification still runs for an approved track', async () => {
  const run = await build({}, ['one'], { verifiers: ['tested'] })
  assert.deepEqual([run.status, run.calls], ['complete', ['demo:one', 'demo:verify:1']])
})

test('a pending slice named verify1 is distinct from the first verifier', async () => {
  const run = await build({ codexExit: 17 }, ['one', 'verify1'], { verifiers: ['tested'] })
  assert.deepEqual(run.notStarted, ['demo:verify1', 'demo:verify:1'])
})
