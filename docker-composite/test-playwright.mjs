#!/usr/bin/env node
// Verify playwright can detect JS errors by injecting one and catching it
import { chromium } from 'playwright'

const browser = await chromium.launch()
const page = await browser.newPage()

// Navigate to a page with a deliberate JS error, and wait for Playwright to report it
const pageError = page.waitForEvent('pageerror', { timeout: 10000 }).then(() => true, () => false)
await page.goto('data:text/html,<script>undefined.forceError()</script>')
const errorCaught = await pageError

await browser.close()

if (!errorCaught) {
    console.error('❌ Playwright failed to detect injected JS error')
    process.exit(1)
}

console.log('✓ Playwright + Chromium can detect JS errors')
