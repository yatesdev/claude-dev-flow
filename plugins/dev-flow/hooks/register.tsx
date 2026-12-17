import type { EngineInterface, Register } from 'claude-code'

const WORKTREE = /\/\.claude\/worktrees\/[^/]+$/
const MODES = { '1': 'beside', '2': 'tab' } as const

let isOpen = false
let close: { cancel: () => void } | undefined

function show($: EngineInterface, open: boolean) {
  isOpen = open
  close?.cancel()
  close = open ? $.clock.after(10000, () => show($, false)) : undefined
  $.ui.invalidate('ui.render')
}

async function hunk($: EngineInterface, mode: 'beside' | 'tab') {
  show($, false)
  const ran = await $.process.run(['sh', `${$.plugin.root}/scripts/hunk.sh`, await $.session.cwd(), mode])
  if (ran.exitCode !== 0) $.ui.toast(ran.stderr.trim() || `hunk.sh exited ${ran.exitCode}`)
}

export const register: Register = on => {
  on('ui.key', { component: 'Prompt', key: ['space', ' '], ctrl: true }, async ($, e, next) => {
    if (!WORKTREE.test(await $.session.cwd())) return next(e)
    show($, !isOpen)
    return {}
  })

  on('ui.key', { component: 'Prompt', key: ['1', '2', '3', 'escape'] }, ($, e, next) => {
    if (!isOpen) return next(e)
    if (e.key === '1' || e.key === '2') void hunk($, MODES[e.key])
    else show($, false)
    return {}
  })

  on('ui.render', { component: 'AbovePrompt' }, ($, e, next) => {
    if (!isOpen || e.props.hasSurvey) return next(e)
    const { Box, Button } = $.ui.resolve(e)
    return (
      <Box width="100%" justifyContent="flex-end">
        <Box borderStyle="round" gap={2} paddingX={1}>
          <Button key="beside" hotkey="1" plain label="Side by Side" onPress={() => hunk($, 'beside')} />
          <Button key="tab" hotkey="2" plain label="Tab" onPress={() => hunk($, 'tab')} />
          <Button key="cancel" hotkey="3" plain label="Cancel" onPress={() => show($, false)} />
        </Box>
      </Box>
    )
  })
}
