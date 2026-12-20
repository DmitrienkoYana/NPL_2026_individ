use "src/CommentCollector.sml";

structure Main =
struct
  fun run (inputs : string list, output : string) =
    if null inputs then
      raise Fail "at least one input file is required"
    else
      let val result = CommentCollector.run (inputs, output)
          val count = List.length (List.filter
            (fn CommentCollector.Comment _ => true | _ => false) result)
      in print ("Comments: " ^ Int.toString count ^ "\n");
         print ("Report: " ^ output ^ "\n");
         if CommentCollector.hasErrors result then
           print "WARNING: unclosed comments found (see report)\n"
         else ();
         result
      end
end;
