import type { EngineInterface, Register } from 'claude-code'

type Action = { submit: string } | { fill: string } | { hunk: 'beside' | 'tab' } | { open: 'diff' }
type Item = { key: string; label: string; when?: 'worktree' | 'coordinated' | 'other'; action: Action }
type Menu = 'main' | 'diff'

const WORKTREE = /\/\.claude\/worktrees\/[^/]+$/

const MENUS: Record<Menu, Item[]> = {
  main: [
    { key: 'd', label: 'Diff', when: 'worktree', action: { open: 'diff' } },
    { key: 'r', label: 'Review', when: 'worktree', action: { submit: '/dev-flow-review' } },
    { key: 'f', label: 'Feedback', when: 'worktree', action: { submit: '/dev-flow-feedback' } },
    { key: 'q', label: 'Done', when: 'worktree', action: { fill: '/dev-flow-done' } },
    { key: 'p', label: 'Report', when: 'coordinated', action: { fill: '/dev-flow-report ' } },
    { key: 's', label: 'Start', when: 'other', action: { fill: '/dev-flow-start ' } },
    { key: 'p', label: 'PR Review', when: 'other', action: { fill: '/dev-flow-pr-review ' } },
    { key: 't', label: 'Ticket', when: 'other', action: { submit: '/dev-flow-ticket' } },
    { key: 'c', label: 'Coordinate', when: 'other', action: { fill: '/dev-flow-coordinate ' } },
  ],
  diff: [
    { key: 'd', label: 'Side by Side', action: { hunk: 'beside' } },
    { key: 't', label: 'Tab', action: { hunk: 'tab' } },
  ],
}
const KEYS = ['d', 'r', 'f', 'q', 'p', 's', 't', 'c', 'x', 'escape']

let menu: Menu | undefined
let isDraft = false
let isWorktree = false
let isCoordinated = false
let close: { cancel: () => void } | undefined

function items(m: Menu) {
  const ok = { worktree: isWorktree, coordinated: isCoordinated, other: !isWorktree }
  return MENUS[m].filter(i => !i.when || ok[i.when])
}

function show($: EngineInterface, m: Menu | undefined) {
  menu = m
  close?.cancel()
  close = m ? $.clock.after(10000, () => show($, undefined)) : undefined
  $.ui.invalidate('ui.render')
}

async function act($: EngineInterface, action: Action) {
  if ('open' in action) return show($, action.open)
  show($, undefined)
  if ('submit' in action) return void (await $.prompt.submit({ text: action.submit, asUser: true }))
  if ('fill' in action) return void (await $.prompt.fill({ text: action.fill }))
  const ran = await $.process.run(['sh', `${$.plugin.root}/scripts/hunk.sh`, await $.session.cwd(), action.hunk])
  if (ran.exitCode !== 0) $.ui.toast(ran.stderr.trim() || `hunk.sh exited ${ran.exitCode}`)
}

export const register: Register = on => {
  on('session.start', async ($, e, next) => {
    const started = await next(e)
    isWorktree = WORKTREE.test(e.cwd)
    if (isWorktree) {
      const ran = await $.process.run(['sh', `${$.plugin.root}/scripts/coord-context.sh`], { stdin: JSON.stringify({ cwd: e.cwd }) })
      isCoordinated = ran.stdout.startsWith('Coordinator:')
    }
    return started
  })

  on('ui.render', { component: 'PromptHint' }, ($, e, next) => {
    isDraft = e.props.isDraft
    return next(e)
  })

  on('ui.key', { component: 'Prompt', key: ';' }, ($, e, next) => {
    if (isDraft && !e.meta) return next(e)
    show($, menu ? undefined : 'main')
    return {}
  })

  on('ui.key', { component: 'Prompt', key: KEYS }, ($, e, next) => {
    if (!menu || e.ctrl || e.meta) return next(e)
    const item = items(menu).find(i => i.key === e.key)
    if (item) void act($, item.action)
    else if (e.key === 'x' || e.key === 'escape') show($, undefined)
    else return next(e)
    return {}
  })

  on('ui.render', { component: 'AbovePrompt' }, ($, e, next) => {
    if (!menu || e.props.hasSurvey) return next(e)
    const { Box, Button } = $.ui.resolve(e)
    return (
      <Box width="100%" justifyContent="flex-end">
        <Box borderStyle="round" gap={2} paddingX={1}>
          {items(menu).map(i => (
            <Button key={`${menu}-${i.key}`} hotkey={i.key} plain label={i.label} onPress={() => act($, i.action)} />
          ))}
          <Button key="cancel" hotkey="x" plain label="Cancel" onPress={() => show($, undefined)} />
        </Box>
      </Box>
    )
  })
}
