import std/[net, os, strutils]

when isMainModule:
  if paramCount() != 3:
    quit("Usage: ./client HOST PORT MASK", QuitFailure)
  try:
    let port = parseInt(paramStr(2))
    if port < 1 or port > 65535: raise newException(ValueError, "Invalid port")
    let sock = newSocket()
    sock.connect(paramStr(1), Port(port))
    sock.send(paramStr(3) & "\n")
    let first = sock.recvLine().strip()
    echo first
    if first.startsWith("COUNT "):
      while true:
        let line = sock.recvLine().strip()
        echo line
        if line == "END": break
    sock.close()
  except CatchableError as ex:
    quit("ERROR " & ex.msg, QuitFailure)
