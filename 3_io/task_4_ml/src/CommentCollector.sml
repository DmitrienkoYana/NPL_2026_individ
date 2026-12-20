structure CommentCollector =
struct
  datatype finding = Comment of {file : string, line : int, body : string}
                   | Unclosed of {file : string, line : int}

  fun scan (filename : string, source : string) : finding list =
    let
      val n = size source
      val pos = ref 0
      val line = ref 1
      val inString = ref false
      val escaped = ref false
      val depth = ref 0
      val firstLine = ref 0
      val contentStart = ref 0
      val found = ref ([] : finding list)
      fun at i = String.sub (source, i)
      fun pair a b = !pos + 1 < n andalso at (!pos) = a
                     andalso at (!pos + 1) = b
      fun advance () =
        (if at (!pos) = #"\n" then line := !line + 1 else ();
         pos := !pos + 1)
      fun advanceTwo () = (advance (); advance ())
    in
      while !pos < n do
        if !depth > 0 then
          if pair #"(" #"*" then (depth := !depth + 1; advanceTwo ())
          else if pair #"*" #")" then
            (depth := !depth - 1;
             if !depth = 0 then
               found := Comment {file = filename, line = !firstLine,
                                 body = String.substring (source, !contentStart,
                                                          !pos - !contentStart)} :: !found
             else ();
             advanceTwo ())
          else advance ()
        else if !inString then
          if !escaped then (escaped := false; advance ())
          else if at (!pos) = #"\\" then (escaped := true; advance ())
          else if at (!pos) = #"\"" then (inString := false; advance ())
          else advance ()
        else if pair #"(" #"*" then
          (depth := 1; firstLine := !line; advanceTwo (); contentStart := !pos)
        else if at (!pos) = #"\"" then (inString := true; advance ())
        else advance ();
      if !depth > 0 then
        found := Unclosed {file = filename, line = !firstLine} :: !found
      else ();
      List.rev (!found)
    end

  fun readFile path =
    let val stream = TextIO.openIn path
        val data = (TextIO.inputAll stream)
                   handle ex => (TextIO.closeIn stream; raise ex)
    in TextIO.closeIn stream; data end

  fun writeFile (path, text) =
    let val stream = TextIO.openOut path
    in (TextIO.output (stream, text); TextIO.closeOut stream)
       handle ex => (TextIO.closeOut stream; raise ex)
    end

  fun escapeBody body =
    String.translate (fn #"\n" => "\\n" | #"\r" => "\\r"
                       | #"\t" => "\\t" | #"\\" => "\\\\"
                       | c => String.str c) body

  fun format (Comment {file, line, body}) =
        file ^ ":" ^ Int.toString line ^ ": " ^ escapeBody body ^ "\n"
    | format (Unclosed {file, line}) =
        "ERROR " ^ file ^ ":" ^ Int.toString line ^ ": unclosed comment\n"

  fun hasErrors findings = List.exists (fn Unclosed _ => true | _ => false) findings

  fun collect paths = List.concat (map (fn path => scan (path, readFile path)) paths)

  fun run (paths, output) =
    let val result = collect paths
        val report = String.concat (map format result)
    in writeFile (output, report); result end
end
