use "src/CommentCollector.sml";

val passed = ref 0;
fun check (title, ok) =
  if ok then (passed := !passed + 1; print ("OK " ^ Int.toString (!passed) ^ ": " ^ title ^ "\n"))
  else (TextIO.output (TextIO.stdErr, "FAIL: " ^ title ^ "\n");
        OS.Process.exit OS.Process.failure);

fun onlyComments xs = List.filter (fn CommentCollector.Comment _ => true | _ => false) xs;
fun isUnclosed (CommentCollector.Unclosed _) = true | isUnclosed _ = false;
fun bodyOf (CommentCollector.Comment {body, ...}) = body
  | bodyOf _ = "";
fun lineOf (CommentCollector.Comment {line, ...}) = line
  | lineOf (CommentCollector.Unclosed {line, ...}) = line;

val example = CommentCollector.scan ("sample.sml", CommentCollector.readFile "data/example.sml");
val comments = onlyComments example;
val _ = check ("three comments extracted", length comments = 3);
val _ = check ("initial line numbers", map lineOf comments = [2,4,7]);
val _ = check ("first content", bodyOf (hd comments) = " First comment ");
val _ = check ("nested delimiters kept", List.exists
  (fn c => String.isSubstring "(* Inner comment *)" (bodyOf c)) comments);
val _ = check ("string literal ignored", length comments = 3);
val _ = check ("no false unclosed error", not (CommentCollector.hasErrors example));
val _ = check ("empty input", null (CommentCollector.scan ("none", "")));
val _ = check ("no comments", null (CommentCollector.scan ("none", "val a = 2")));
val _ = check ("single-line nested", length (CommentCollector.scan ("x", "(* a (* b *) c *)")) = 1);
val _ = check ("adjacent comments", length (CommentCollector.scan ("x", "(*a*)(*b*)")) = 2);
val _ = check ("escaped quotes inside string", null (CommentCollector.scan ("x", "val s = \"\\\"(*x*)\"")));
val _ = check ("comment after string", length (CommentCollector.scan ("x", "val s = \"abc\" (*yes*)")) = 1);
val _ = check ("unclosed detected", CommentCollector.hasErrors (CommentCollector.scan ("x", "(* abc")));
val _ = check ("unclosed initial line", lineOf (hd (CommentCollector.scan ("x", "val a=0\n(* abc"))) = 2);
val _ = check ("nested unclosed", CommentCollector.hasErrors (CommentCollector.scan ("x", "(* a (* b *)")));
val _ = check ("SIG file read", length (onlyComments
  (CommentCollector.scan ("x", CommentCollector.readFile "data/example.sig"))) = 1);
val _ = check ("multiple input files", length (onlyComments
  (CommentCollector.collect ["data/example.sml", "data/example.sig"])) = 4);
val _ = check ("reports have line labels", String.isSubstring "sample.sml:2:"
  (CommentCollector.format (hd comments)));
val _ = check ("unclosed report labeled ERROR", String.isPrefix "ERROR "
  (CommentCollector.format (hd (CommentCollector.scan ("x", "(*")))));
val _ = (CommentCollector.writeFile ("output/test_report.txt", "test\n");
  check ("output file can be saved", CommentCollector.readFile "output/test_report.txt" = "test\n"));
val _ = check ("newlines escaped", CommentCollector.escapeBody "a\nb" = "a\\nb");
val _ = check ("empty body supported", bodyOf (hd (CommentCollector.scan ("x", "(**)"))) = "");
val _ = print ("TOTAL: " ^ Int.toString (!passed) ^ " / 22 tests passed\n");
val _ = OS.Process.exit OS.Process.success;
