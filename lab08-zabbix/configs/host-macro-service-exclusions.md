# Host macro: ignore Oracle's cloud agents in service discovery

Set on SRV01 and DC01 (Data collection > Hosts > host > Macros > Inherited and host macros),
overriding the template value instead of editing the template.

| Macro | Change |
|---|---|
| `{$SERVICE.NAME.NOT_MATCHES}` | Template value with `cloudbase-init\|` inserted straight after `^(?:` |

Result: `^(?:cloudbase-init|RemoteRegistry|MMCSS|...)$`

After saving, run *Discovery rules > Windows services discovery > Execute now*.
`wlp-agent` on DC01 is another Oracle agent and can be excluded the same way.
