import type { EngineInterface, Register } from 'claude-code'

const WORKTREE = /\/\.claude\/worktrees\/[^/]+$/

let isOpen = false
let isDraft = false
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
  on('ui.render', { component: 'PromptHint' }, ($, e, next) => {
    isDraft = e.props.isDraft
    return next(e)
  })

  on('ui.key', { component: 'Prompt', key: ';' }, async ($, e, next) => {
    if ((isDraft && !e.meta) || !WORKTREE.test(await $.session.cwd())) return next(e)
    show($, !isOpen)
    return {}
  })

  on('ui.key', { component: 'Prompt', key: ['d', 't', 'x', 'escape'] }, ($, e, next) => {
    if (!isOpen || e.ctrl || e.meta) return next(e)
    if (e.key === 'd') void hunk($, 'beside')
    else if (e.key === 't') void hunk($, 'tab')
    else show($, false)
    return {}
  })

  on('ui.render', { component: 'AbovePrompt' }, ($, e, next) => {
    if (!isOpen || e.props.hasSurvey) return next(e)
    const { Box, Button } = $.ui.resolve(e)
    return (
      <Box width="100%" justifyContent="flex-end">
        <Box borderStyle="round" gap={2} paddingX={1}>
          <Button key="beside" hotkey="d" plain label="Side by Side" onPress={() => hunk($, 'beside')} />
          <Button key="tab" hotkey="t" plain label="Tab" onPress={() => hunk($, 'tab')} />
          <Button key="cancel" hotkey="x" plain label="Cancel" onPress={() => show($, false)} />
        </Box>
      </Box>
    )
  })
}
