import std/[net, os, strutils]
import words

proc runServer(port: int, dictionaryPath: string) =
  let words = loadDictionary(dictionaryPath)
  let listener = newSocket()
  listener.setSockOpt(OptReuseAddr, true)
  listener.bindAddr(Port(port), "127.0.0.1")
  listener.listen()
  echo "Nim dictionary server on 127.0.0.1:", port, " words=", words.len
  while true:
    var client: Socket
    listener.accept(client)
    try:
      let mask = client.recvLine().strip()
      if not validMask(mask):
        client.send("ERR invalid_mask\n")
      else:
        let found = findWords(words, mask)
        client.send("COUNT " & $found.len & "\n")
        for word in found:
          client.send(word & "\n")
        client.send("END\n")
    except CatchableError as ex:
      echo "Client error: ", ex.msg
    finally:
      client.close()

when isMainModule:
  if paramCount() != 2:
    quit("Usage: ./server PORT DICTIONARY.txt", QuitFailure)
  try:
    let port = parseInt(paramStr(1))
    if port < 1 or port > 65535: raise newException(ValueError, "Invalid port")
    runServer(port, paramStr(2))
  except CatchableError as ex:
    quit("ERROR " & ex.msg, QuitFailure)
