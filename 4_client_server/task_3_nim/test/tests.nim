import std/unittest
import words

suite "4.3 dictionary mask matching":
  test "one wildcard":
    check matches("cat", "c?t")
  test "three wildcards":
    check matches("cat", "???")
  test "exact match":
    check matches("cat", "cat")
  test "case insensitive":
    check matches("Cat", "cAt")
  test "different length fails":
    check not matches("cart", "c?t")
  test "literal mismatch":
    check not matches("cat", "b?t")
  test "mask empty rejected":
    check not validMask("")
  test "mask punctuation rejected":
    check not validMask("c*t")
  test "valid mask accepted":
    check validMask("c??")
  test "dictionary sorted and deduplicated":
    let words = loadDictionary("data/dictionary.txt")
    check words == @["bag", "bar", "bat", "can", "cap", "car", "care", "cart", "cat", "core", "dig", "dog", "dug"]
  test "result sorted":
    let found = findWords(loadDictionary("data/dictionary.txt"), "ca?")
    check found == @["can", "cap", "car", "cat"]
  test "no matching words":
    check findWords(loadDictionary("data/dictionary.txt"), "zzz").len == 0
  test "invalid mask raises":
    expect ValueError:
      discard findWords(@["cat"], "c*")
  test "word with four characters":
    check findWords(loadDictionary("data/dictionary.txt"), "c???") == @["care", "cart", "core"]
