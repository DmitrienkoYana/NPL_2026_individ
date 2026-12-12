let passed = ref 0

let check label condition =
  if not condition then failwith ("Тест не пройден: " ^ label);
  incr passed;
  Printf.printf "OK: %s\n" label

let result w h =
  match Squares.solve w h with
  | Ok x -> x
  | Error message -> failwith message

let expected_cases = [
  (1, 1, 1); (1, 7, 7); (2, 3, 3); (3, 5, 4);
  (4, 6, 3); (5, 6, 5); (6, 7, 5); (7, 8, 7);
  (8, 8, 1); (9, 10, 6)
]

let () =
  List.iter
    (fun (w, h, expected) ->
       check (Printf.sprintf "%dx%d: минимум %d" w h expected)
         ((result w h).minimum = expected))
    expected_cases;
  check "симметрия 3x5 и 5x3" ((result 3 5).minimum = (result 5 3).minimum);
  check "симметрия 7x8 и 8x7" ((result 7 8).minimum = (result 8 7).minimum);
  check "число квадратов в плане равно минимуму"
    (List.for_all
       (fun (w, h, _) ->
          let a = result w h in
          Squares.count_squares a.plan = a.minimum)
       expected_cases);
  check "суммарная площадь квадратов сохранена"
    (List.for_all
       (fun (w, h, _) -> Squares.square_area (result w h).plan = w * h)
       expected_cases);
  check "нулевая ширина запрещена" (match Squares.solve 0 4 with Error _ -> true | _ -> false);
  check "отрицательная высота запрещена" (match Squares.solve 4 (-2) with Error _ -> true | _ -> false);
  check "слишком большие стороны запрещены" (match Squares.solve 31 5 with Error _ -> true | _ -> false);
  check "план для квадрата — один квадрат"
    (match (result 5 5).plan with Squares.Square 5 -> true | _ -> false);
  check "каждый разрез проходит через весь текущий кусок"
    (List.for_all
       (fun (w, h, _) -> Squares.valid_plan w h (result w h).plan)
       expected_cases);
  check "план содержит описание разреза"
    (String.contains (Squares.format_plan ((result 3 5).plan)) 'x' ||
     String.contains (Squares.format_plan ((result 3 5).plan)) 'y');
  check "для симметрии задействована мемоизация"
    ((result 9 10).cached_states > 0);
  Printf.printf "ИТОГО: %d из %d тестов пройдено\n" !passed !passed
