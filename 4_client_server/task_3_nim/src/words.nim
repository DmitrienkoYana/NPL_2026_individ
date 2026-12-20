import std/[strutils, algorithm, sets]

proc isAsciiLetter(c: char): bool =
  (c >= 'a' and c <= 'z') or (c >= 'A' and c <= 'Z')

proc validMask*(mask: string): bool =
  if mask.len == 0 or mask.len > 100: return false
  for c in mask:
    if not isAsciiLetter(c) and c != '?': return false
  true

proc matches*(word, mask: string): bool =
  if word.len != mask.len: return false
  for i in 0 ..< word.len:
    if mask[i] != '?' and word[i].toLowerAscii != mask[i].toLowerAscii:
      return false
  true

proc loadDictionary*(path: string): seq[string] =
  var seen = initHashSet[string]()
  for raw in lines(path):
    let word = raw.strip().toLowerAscii()
    if word.len == 0: continue
    if word.len > 100: raise newException(ValueError, "Word is too long")
    for c in word:
      if not isAsciiLetter(c):
        raise newException(ValueError, "Dictionary must contain ASCII letters only")
    if word notin seen:
      seen.incl(word)
      result.add(word)
  result.sort()

proc findWords*(dictionary: seq[string], mask: string): seq[string] =
  if not validMask(mask): raise newException(ValueError, "Invalid mask")
  for word in dictionary:
    if matches(word, mask): result.add(word)
  result.sort()
