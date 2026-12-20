use "src/Main.sml";
val sample = Main.run (["data/example.sml", "data/example.sig"], "output/report.txt");
val invalid = Main.run (["data/unclosed.sml"], "output/invalid_report.txt");
