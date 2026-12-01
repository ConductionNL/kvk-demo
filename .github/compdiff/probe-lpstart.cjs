// Draft-only probe (lane KD2): computed styles of the start page, printed to the job log.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE)
;(async () => {
	const browser = await chromium.launch({ executablePath: process.env.CHROME, args: ['--no-sandbox'] })
	const page = await browser.newPage({ viewport: { width: 1440, height: 900 } })
	await page.goto('http://localhost:8080/login')
	await page.fill('#user', process.env.COMPDIFF_USER)
	await page.fill('#password', process.env.COMPDIFF_PASSWORD)
	await Promise.all([page.waitForNavigation({ timeout: 90000 }), page.click('button[type=submit]')])
	await page.goto('http://localhost:8080/index.php/apps/launchpad/start', { waitUntil: 'load' })
	await page.waitForTimeout(15000)
	const out = await page.evaluate(() => {
		const pick = (sel, props) => [...document.querySelectorAll(sel)].slice(0, 3).map((el) => {
			const cs = getComputedStyle(el)
			const r = el.getBoundingClientRect()
			const o = { sel, cls: el.className && el.className.baseVal === undefined ? el.className : '', id: el.id, rect: [r.x, r.y, r.width, r.height].map(Math.round) }
			for (const p of props) o[p] = cs.getPropertyValue(p)
			o.chain = []
			for (let a = el.parentElement, i = 0; a && i < 6; a = a.parentElement, i++) o.chain.push((a.id ? '#' + a.id : '') + '.' + String(a.className).split(' ').slice(0, 3).join('.'))
			return o
		})
		const sheets = [...document.styleSheets].map((s) => s.href || 'inline').filter((h) => /thematiq|launchpad/.test(h))
		return {
			sheets,
			app: pick('#launchpad-app', ['max-width', 'padding-left']),
			container: pick('.launchpad-container', ['max-width', 'padding-left', 'padding-right', 'margin-left', 'box-sizing', 'width']),
			grid: pick('.grid-stack', ['--gs-item-margin-left', '--gs-item-margin-top', 'width']),
			item: pick('.grid-stack-item-content', ['left', 'top']),
			header: pick('.cn-header-widget', ['padding-left', 'background-color']),
			title: pick('.cn-header-widget__title, h1, h2', ['font-size', 'font-family', 'color', 'line-height']),
			subtitle: pick('.cn-header-widget__subtitle', ['font-size', 'font-weight']),
		}
	})
	console.log(JSON.stringify(out, null, 1))
	await browser.close()
})().catch((e) => { console.log('probe failed', e.message); process.exit(0) })
