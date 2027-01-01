const assert = require('assert')
const fs = require('fs')
const path = require('path')
const vm = require('vm')

const source = fs.readFileSync(path.join(__dirname, '..', 'qml', 'js', 'PriceUtils.js'), 'utf8')
const context = {}
vm.createContext(context)
vm.runInContext(source, context)

const prices = [
    { TimeDK: '2027-01-01T00:00:00' },
    { TimeDK: '2027-01-01T01:00:00' },
    { TimeDK: '2027-01-01T02:00:00' }
]
const cases = [
    { prices: [], now: '2027-01-01T00:00:00', expected: -1 },
    { prices: prices, now: '2026-12-31T23:59:00', expected: -1 },
    { prices: prices, now: '2027-01-01T00:00:00', expected: 0 },
    { prices: prices, now: '2027-01-01T00:30:00', expected: 0 },
    { prices: prices, now: '2027-01-01T01:00:00', expected: 1 },
    { prices: prices, now: '2027-01-01T03:00:00', expected: 2 }
]

for (const test of cases)
    assert.strictEqual(context.currentPriceIndex(test.prices, test.now), test.expected)

console.log('PriceUtils: 6 tests bestået')
