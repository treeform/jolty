import std/[times, tables]
import boxy

var
  perfMetricsStart: Table[string, float]
  perfMetricsRaw: Table[string, float]
  perfMetrics*: Table[string, float]

proc measureStart*(what: string) =
  let start = epochTime()
  perfMetricsStart[what] = start

proc measureEnd*(what: string) =
  let finish = epochTime()
  let start = perfMetricsStart[what]
  perfMetricsRaw[what] = finish - start
  if what notin perfMetrics:
    perfMetrics[what] = perfMetricsRaw[what]
  # Weighted average
  let a = 0.1
  perfMetrics[what] = perfMetrics[what] * (1 - a) + perfMetricsRaw[what] * a
