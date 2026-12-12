let print_one width height show_plan =
  match Squares.solve width height with
  | Error message ->
      Printf.printf "%dx%d — ОШИБКА: %s\n" width height message;
      false
  | Ok answer ->
      Printf.printf "%dx%d — минимум квадратов: %d; состояний в памяти: %d\n"
        width height answer.minimum answer.cached_states;
      if show_plan then (
        print_endline "Оптимальное разбиение:";
        print_string (Squares.format_plan answer.plan)
      );
      true

let parse_positive text =
  match int_of_string_opt text with
  | Some n when n > 0 -> Some n
  | _ -> None

let run_file path =
  let input = open_in path in
  let good = ref true in
  let line_number = ref 0 in
  (try
     while true do
       let raw = input_line input in
       incr line_number;
       let line = String.trim raw in
       if line <> "" && line.[0] <> '#' then (
         match String.split_on_char '\t' line with
         | [w; h] -> (
             match (parse_positive w, parse_positive h) with
             | Some width, Some height ->
                 if not (print_one width height false) then good := false
             | _ ->
                 Printf.printf "Строка %d — ОШИБКА: нужны два положительных целых числа\n" !line_number;
                 good := false)
         | _ ->
             Printf.printf "Строка %d — ОШИБКА: нужны два поля через TAB\n" !line_number;
             good := false
       )
     done
   with End_of_file -> close_in input);
  !good

let usage () =
  prerr_endline "Запуск: ./build/squares ШИРИНА ВЫСОТА";
  prerr_endline "     или ./build/squares --file data/cases.tsv";
  exit 2

let () =
  match Array.to_list Sys.argv with
  | [_; "--file"; path] ->
      (try if not (run_file path) then exit 1
       with Sys_error error -> prerr_endline error; exit 1)
  | [_; w; h] -> (
      match (parse_positive w, parse_positive h) with
      | Some width, Some height ->
          if not (print_one width height true) then exit 1
      | _ -> usage ())
  | _ -> usage ()
