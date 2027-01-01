function pad(n) {
    return n < 10 ? "0" + n : "" + n
}

function dkkPerKwh(priceDkkMwh) {
    return priceDkkMwh / 1000.0
}

function formatTotalKr(totalKwh) {
    return totalKwh.toFixed(2).replace(".", ",")
}

function formatOre(priceDkkMwh) {
    return Math.round(dkkPerKwh(priceDkkMwh) * 100).toString()
}

function formatKr(priceDkkMwh) {
    return dkkPerKwh(priceDkkMwh).toFixed(2).replace(".", ",")
}

function priceLevel(priceDkkMwh) {
    var kr = dkkPerKwh(priceDkkMwh)
    if (kr < 0.50) return 0
    if (kr < 1.00) return 1
    if (kr < 2.00) return 2
    return 3
}

function totalPriceLevel(totalKwh) {
    if (totalKwh < 1.00) return 0
    if (totalKwh < 2.00) return 1
    if (totalKwh < 3.00) return 2
    return 3
}

function currentPriceIndex(prices, nowISO) {
    var current = -1
    for (var i = 0; i < prices.length; i++) {
        if (prices[i]["TimeDK"] <= nowISO)
            current = i
        else
            break
    }
    return current
}
