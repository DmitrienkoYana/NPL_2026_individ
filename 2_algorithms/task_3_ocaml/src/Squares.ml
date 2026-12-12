(* Minimum number of squares under guillotine cuts on integer coordinates. *)

type plan =
  | Square of int
  | Vertical of int * plan * plan
  | Horizontal of int * plan * plan

type answer = {
  minimum : int;
  plan : plan;
  cached_states : int;
}

let solve width height =
  if width <= 0 || height <= 0 then
    Error "ширина и высота должны быть положительными"
  else if width > 30 || height > 30 then
    Error "стороны больше 30 не поддерживаются в демонстрации"
  else
    let memo = Hashtbl.create 256 in
    let rec minimum w h =
      let key = (min w h, max w h) in
      match Hashtbl.find_opt memo key with
      | Some value -> value
      | None ->
          let best = ref max_int in
          if w = h then best := 1
          else (
            for cut = 1 to w / 2 do
              let candidate = minimum cut h + minimum (w - cut) h in
              best := min !best candidate
            done;
            for cut = 1 to h / 2 do
              let candidate = minimum w cut + minimum w (h - cut) in
              best := min !best candidate
            done
          );
          Hashtbl.add memo key !best;
          !best
    in
    let rec reconstruct w h =
      if w = h then Square w
      else
        let goal = minimum w h in
        let rec vertical cut =
          if cut > w / 2 then horizontal 1
          else if minimum cut h + minimum (w - cut) h = goal then
            Vertical (cut, reconstruct cut h, reconstruct (w - cut) h)
          else vertical (cut + 1)
        and horizontal cut =
          if cut > h / 2 then failwith "оптимальный разрез не найден"
          else if minimum w cut + minimum w (h - cut) = goal then
            Horizontal (cut, reconstruct w cut, reconstruct w (h - cut))
          else horizontal (cut + 1)
        in
        vertical 1
    in
    let result = minimum width height in
    let cuts = reconstruct width height in
    Ok { minimum = result; plan = cuts; cached_states = Hashtbl.length memo }

let rec count_squares = function
  | Square _ -> 1
  | Vertical (_, a, b) | Horizontal (_, a, b) ->
      count_squares a + count_squares b

let rec square_area = function
  | Square side -> side * side
  | Vertical (_, a, b) | Horizontal (_, a, b) ->
      square_area a + square_area b

let format_plan plan =
  let buffer = Buffer.create 256 in
  let rec add depth = function
    | Square side ->
        Buffer.add_string buffer
          (Printf.sprintf "%sквадрат %dx%d\n" (String.make (depth * 2) ' ') side side)
    | Vertical (cut, a, b) ->
        Buffer.add_string buffer
          (Printf.sprintf "%sвертикальный разрез на x=%d\n"
             (String.make (depth * 2) ' ') cut);
        add (depth + 1) a;
        add (depth + 1) b
    | Horizontal (cut, a, b) ->
        Buffer.add_string buffer
          (Printf.sprintf "%sгоризонтальный разрез на y=%d\n"
             (String.make (depth * 2) ' ') cut);
        add (depth + 1) a;
        add (depth + 1) b
  in
  add 0 plan;
  Buffer.contents buffer

(* The reconstructed tree must respect the permitted full-piece cuts. *)
let rec valid_plan width height = function
  | Square side -> width = height && side = width
  | Vertical (cut, left, right) ->
      cut > 0 && cut < width
      && valid_plan cut height left
      && valid_plan (width - cut) height right
  | Horizontal (cut, top, bottom) ->
      cut > 0 && cut < height
      && valid_plan width cut top
      && valid_plan width (height - cut) bottom
