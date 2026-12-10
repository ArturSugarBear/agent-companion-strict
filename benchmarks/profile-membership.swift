import Foundation

// Microbenchmark for the exact array-vs-Set membership operation used by
// Ingester.fullScan() when checking enabled profile IDs. This is NOT an
// end-to-end application benchmark.
let copyCount = Int(ProcessInfo.processInfo.environment["COPIES"] ?? "500000") ?? 500000
let profileCount = Int(ProcessInfo.processInfo.environment["PROFILES"] ?? "8") ?? 8
let repeats = Int(ProcessInfo.processInfo.environment["REPEATS"] ?? "7") ?? 7
precondition(copyCount > 0 && profileCount > 0 && repeats > 0)

let ids = (0..<profileCount).map(Int64.init)
let rows = (0..<copyCount).map { Int64($0 % max(profileCount * 2, 1)) }
let set = Set(ids)

func measure(_ body: () -> Int) -> (Double, Int) {
    let start = ContinuousClock.now
    let count = body()
    let elapsed = start.duration(to: .now)
    let seconds = Double(elapsed.components.seconds)
        + Double(elapsed.components.attoseconds) / 1e18
    return (seconds, count)
}

var arrayTimes: [Double] = []
var setTimes: [Double] = []
var expected = 0
for _ in 0..<repeats {
    let arrayResult = measure {
        rows.reduce(into: 0) { if ids.contains($1) { $0 += 1 } }
    }
    let setResult = measure {
        rows.reduce(into: 0) { if set.contains($1) { $0 += 1 } }
    }
    precondition(arrayResult.1 == setResult.1, "membership implementations disagree")
    expected = arrayResult.1
    arrayTimes.append(arrayResult.0)
    setTimes.append(setResult.0)
}

func median(_ values: [Double]) -> Double { values.sorted()[values.count / 2] }
let arrayMedian = median(arrayTimes)
let setMedian = median(setTimes)
print("copies=\(copyCount) profiles=\(profileCount) repeats=\(repeats) matches=\(expected)")
print(String(format: "array_median_s=%.6f set_median_s=%.6f speedup=%.2fx",
             arrayMedian, setMedian, arrayMedian / max(setMedian, 1e-12)))
