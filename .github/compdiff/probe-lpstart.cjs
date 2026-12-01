// Draft-only probe (lane KD2): computed styles of the start page, printed to the job log.
const { chromium } = require(process.env.PLAYWRIGHT_MODULE)
;(async () => {
	const browser = await chromium.launch({ executablePath: process.env.CHROME, args: ['--no-sandbox'] })
	const page = await browser.newPage({ viewport: { width: 1440, height: 900 } })
	const nets = []
	page.on('response', async (r) => {
		if (/attention/i.test(r.url())) {
			let body = ''
			try { body = (await r.text()).slice(0, 1500) } catch (e) { body = 'unreadable ' + e.message }
			nets.push({ url: r.url(), status: r.status(), body })
		}
	})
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
		const agendaUl = document.querySelector('.calendar-widget__agenda')
		const rows = [...document.querySelectorAll('.calendar-widget__agenda-row')].slice(0, 2).map((el) => ({ html: el.outerHTML.slice(0, 600), rect: (({ x, y, width, height }) => [x, y, width, height].map(Math.round))(el.getBoundingClientRect()) }))
		return {
			sheets,
			agendaUl: agendaUl ? agendaUl.className : 'none',
			agendaRows: rows,
			agendaTime: pick('.calendar-widget__agenda-time', ['width', 'flex', 'font-size']),
			objectListRow: [...document.querySelectorAll('.cn-object-list-widget tr, [class*=object-list] tr')].slice(0, 2).map((el) => el.outerHTML.slice(0, 500)),
			attentionWidget: [...document.querySelectorAll('[data-testid=attention-widget]')].map((el) => el.outerHTML.slice(0, 1500)),
			attentionRow: [...document.querySelectorAll('[class*=attention] li, [class*=attention] a')].slice(0, 2).map((el) => el.outerHTML.slice(0, 500)),
		}
	})
	out.attentionNet = nets
	console.log(JSON.stringify(out, null, 1))
	await browser.close()
})().catch((e) => { console.log('probe failed', e.message); process.exit(0) })
