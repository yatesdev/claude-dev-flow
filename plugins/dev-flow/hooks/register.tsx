import type { EngineInterface, Register } from 'claude-code'

const WORKTREE = /\/\.claude\/worktrees\/[^/]+$/

let armed = false
let disarm: { cancel: () => void } | undefined

function arm($: EngineInterface, isArmed: boolean) {
  armed = isArmed
  disarm?.cancel()
  disarm = isArmed ? $.clock.after(5000, () => arm($, false)) : undefined
  $.ui.invalidate('ui.render')
}

async function hunk($: EngineInterface, cwd: string, mode: 'beside' | 'tab') {
  arm($, false)
  const ran = await $.process.run(['sh', `${$.plugin.root}/scripts/hunk.sh`, cwd, mode])
  if (ran.exitCode !== 0) $.ui.toast(ran.stderr.trim() || `hunk.sh exited ${ran.exitCode}`)
}

export const register: Register = on => {
  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    if (e.props.hasSurvey) return next(e)
    const cwd = await $.session.cwd()
    if (!WORKTREE.test(cwd)) return next(e)
    const { Box, Button } = $.ui.resolve(e)
    return (
      <Box width="100%" justifyContent="flex-end" gap={2}>
        {armed ? (
          <>
            <Button key="beside" hotkey="1" plain label="Side by Side" onPress={() => hunk($, cwd, 'beside')} />
            <Button key="tab" hotkey="2" plain label="Tab" onPress={() => hunk($, cwd, 'tab')} />
            <Button key="cancel" hotkey="3" plain label="Cancel" onPress={() => arm($, false)} />
          </>
        ) : (
          <Button key="diff" hotkey="1" plain label="Diff" onPress={() => arm($, true)} />
        )}
      </Box>
    )
  })
}
