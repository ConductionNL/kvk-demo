// SPDX-FileCopyrightText: 2026 Conduction B.V.
// SPDX-License-Identifier: EUPL-1.2
//
// Prints the live markup of chosen parts of a page to the job log, for a cloud session that cannot open the demo
// or download the artifact. Measuring aid only: it reports and never fails the job.
//
//   node probe.mjs <path> <user> <password> <css selector>...
const { chromium } = await import(process.env.PLAYWRIGHT_MODULE + '/index.js').then((m) => m.default ?? m)
const [path, user, password, ...selectors] = process.argv.slice(2)
const base = 'http://localhost:8080'
const browser = await chromium.launch({ executablePath: process.env.CHROME || undefined })
try {
	const page = await browser.newPage({ viewport: { width: 1440, height: 1000 } })
	await page.goto(base + '/login', { waitUntil: 'domcontentloaded', timeout: 180000 })
	await page.fill('#user', user, { timeout: 90000 })
	await page.fill('#password', password, { timeout: 90000 })
	await Promise.all([page.waitForURL((u) => !/\/login(\?|$)/.test(u.pathname), { timeout: 180000 }), page.press('#password', 'Enter')])
	await page.goto(base + '/index.php' + path, { waitUntil: 'networkidle', timeout: 180000 }).catch(() => {})
	await page.waitForTimeout(5000)
	for (const sel of selectors) {
		const out = await page.evaluate((s) => [...document.querySelectorAll(s)].slice(0, 6).map((el) => {
			const r = el.getBoundingClientRect()
			const leaves = [...el.querySelectorAll('*')].filter((n) => n.children.length === 0 && n.getBoundingClientRect().width > 0).slice(0, 40).map((n) => {
				const b = n.getBoundingClientRect(), cs = getComputedStyle(n)
				return `${n.tagName.toLowerCase()}.${String(n.className?.baseVal ?? n.className).split(' ').slice(0, 2).join('.')} x=${Math.round(b.left - r.left)} y=${Math.round(b.top - r.top)} w=${Math.round(b.width)} pad=${cs.paddingLeft}/${cs.paddingTop} "${(n.textContent || '').trim().slice(0, 40)}"`
			})
			return `<${el.tagName.toLowerCase()} class="${el.className?.baseVal ?? el.className}"> ${Math.round(r.left)},${Math.round(r.top)} ${Math.round(r.width)}x${Math.round(r.height)}\n  ` + leaves.join('\n  ') + '\n  HTML: ' + el.outerHTML.replace(/\s+/g, ' ').slice(0, 5000)
		}), sel)
		console.log(`::group::probe ${sel} (${out.length})`)
		console.log(out.join('\n\n') || 'no match')
		console.log('::endgroup::')
	}
} catch (e) {
	console.log('probe failed: ' + e.message)
} finally {
	await browser.close()
}
