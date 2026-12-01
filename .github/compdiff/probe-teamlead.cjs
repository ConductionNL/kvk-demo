// Draft-only probe (lane KD3): the greeting band of the team lead's start page, printed to the job log.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE)
;(async () => {
	const browser = await chromium.launch({ executablePath: process.env.CHROME, args: ['--no-sandbox'] })
	const page = await browser.newPage({ viewport: { width: 1440, height: 900 } })
	await page.goto('http://localhost:8080/login')
	await page.fill('#user', process.env.COMPDIFF_TEAMLEAD_USER)
	await page.fill('#password', process.env.COMPDIFF_TEAMLEAD_PASSWORD)
	await Promise.all([page.waitForNavigation({ timeout: 90000 }), page.click('button[type=submit]')])
	await page.goto('http://localhost:8080/index.php/apps/launchpad/start', { waitUntil: 'load' })
	await page.waitForTimeout(15000)
	const out = await page.evaluate(() => {
		const props = ['display', 'position', 'width', 'height', 'inset', 'left', 'right', 'padding', 'box-sizing', 'flex', 'flex-wrap', 'overflow', 'min-width', 'max-width', 'visibility', 'opacity', 'transform']
		const one = (el) => {
			if (!el) return null
			const cs = getComputedStyle(el)
			const r = el.getBoundingClientRect()
			const o = { tag: el.tagName, cls: String(el.className && el.className.baseVal === undefined ? el.className : ''), rect: [r.x, r.y, r.width, r.height].map((v) => Math.round(v * 10) / 10) }
			for (const p of props) o[p] = cs.getPropertyValue(p)
			return o
		}
		const w = document.querySelector('.lp-title-widget')
		const chain = []
		for (let a = w; a && chain.length < 9; a = a.parentElement) chain.push(one(a))
		const h1s = [...document.querySelectorAll('h1')].map((h) => ({ text: h.textContent.trim().slice(0, 60), ...one(h) }))
		return {
			url: location.href,
			widgetFound: !!w,
			chain,
			text: one(document.querySelector('.lp-title-widget__text')),
			figures: one(document.querySelector('.lp-title-widget__figures')),
			figureTiles: [...document.querySelectorAll('.lp-title-widget__figures > *, .lp-title-widget__figures [class*=figure]')].slice(0, 6).map(one),
			summary: one(document.querySelector('.lp-title-widget__summary')),
			date: one(document.querySelector('.lp-title-widget__date')),
			h1s,
			html: w ? w.outerHTML.slice(0, 3000) : 'none',
			scrollW: document.documentElement.scrollWidth,
			news: (() => {
				const c = [...document.querySelectorAll('.announcements-widget--cards > *, .announcements-widget article')][0]
				const out = []
				for (let a = c; a && out.length < 10; a = a.parentElement) {
					const cs = getComputedStyle(a); const r = a.getBoundingClientRect()
					out.push({ cls: String(a.className).slice(0, 90), rect: [r.x, r.y, r.width, r.height].map((v) => Math.round(v * 10) / 10), padding: cs.padding, margin: cs.margin, border: cs.borderWidth, gap: cs.gap })
				}
				return out
			})(),
		}
	})
	console.log(JSON.stringify(out, null, 1))
	await browser.close()
})().catch((e) => { console.log('probe failed', e.message); process.exit(0) })
