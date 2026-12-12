% 5 rows, 5 columns. Each slot is slot(Id, Row, Column, Direction, Length).
% The 3x3 middle square is filled; the border remains empty.
puzzle(5, 5,
    [ slot(a1, 2, 2, across, 3),
      slot(a2, 3, 2, across, 3),
      slot(a3, 4, 2, across, 3),
      slot(d1, 2, 2, down, 3),
      slot(d2, 2, 3, down, 3),
      slot(d3, 2, 4, down, 3)
    ],
    [ten, ore, den, cat, cod, are]
).
