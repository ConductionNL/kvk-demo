// Temporary (lane PX): prints the live chrome DOM (header, app navigation, open app menu) with boxes and key styles.
import { createRequire } from 'node:module'
const require = createRequire(import.meta.url)
const { chromium } = require(process.env.PLAYWRIGHT_MODULE)
const base = 'http://localhost:8080'
const [user, password, url, click] = process.argv.slice(2)
const browser = await chromium.launch({ executablePath: process.env.CHROME, args: ['--no-sandbox'] })
const ctx = await browser.newContext({ viewport: { width: 1440, height: 900 } })
const page = await ctx.newPage()
await page.goto(base + '/login')
await page.fill('#user', user); await page.fill('#password', password)
await Promise.all([page.waitForURL((u) => !/\/login/.test(u.pathname)), page.press('#password', 'Enter')])
await page.goto(base + url, { waitUntil: 'networkidle', timeout: 120000 }).catch(() => {})
await page.waitForTimeout(4000)
if (click) { await page.click(click).catch((e) => console.log('click failed', e.message)); await page.waitForTimeout(2500) }
const out = await page.evaluate(() => {
	const lines = []
	const S = ['display', 'position', 'fontSize', 'fontWeight', 'color', 'backgroundColor', 'borderRadius', 'boxShadow', 'textTransform', 'padding', 'gap', 'borderBottom', 'borderLeft', 'border']
	const walk = (el, d) => {
		if (d > 22) return
		const r = el.getBoundingClientRect(), cs = getComputedStyle(el)
		if (cs.display === 'none' || (r.width === 0 && r.height === 0 && el.tagName !== 'svg')) return
		const own = [...el.childNodes].filter((n) => n.nodeType === 3).map((n) => n.textContent.trim()).join(' ').slice(0, 60)
		const attrs = [...el.attributes].filter((a) => /^(id|class|role|aria-|href|data-|type|alt|title)/.test(a.name)).map((a) => `${a.name}="${a.value.slice(0, 70)}"`).join(' ')
		const st = S.map((k) => [k, cs[k]]).filter(([k, v]) => v && !/^(normal|none|0px|static|rgba\(0, 0, 0, 0\)|block|400)$/.test(v) && !/^0px none/.test(v)).map(([k, v]) => `${k}:${v}`).join('; ')
		lines.push(`${'  '.repeat(d)}<${el.tagName.toLowerCase()} ${attrs}> [${Math.round(r.x)},${Math.round(r.y)} ${Math.round(r.width)}x${Math.round(r.height)}] ${own ? JSON.stringify(own) : ''} {${st}}`)
		if (el.tagName === 'svg') return
		for (const c of el.children) walk(c, d + 1)
	}
	const roots = new Set([...document.querySelectorAll('#header, header, #app-navigation-vue, .app-navigation, [role=menu], [role=dialog], .app-menu, #appmenu, [class*=tour], [class*=Tour]')].filter((e) => !e.parentElement?.closest('#header, header, #app-navigation-vue, .app-navigation, [role=menu], [role=dialog]')))
	for (const r of roots) { lines.push('=== ROOT'); walk(r, 0) }
	return lines.join('\n')
})
console.log(`##### ${user} ${url} click=${click || ''}`)
console.log(out)
await browser.close()
