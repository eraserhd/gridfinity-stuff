$fn = 50;

inch = 25.4;

// closed [length, height], front row to back; A and B share the front row
parallel_thickness = 0.293*inch;
rows = [
    [[1.771, 0.462], [2.131, 0.598]],
    [[2.713, 0.814]],
    [[3.554, 1.159]],
    [[4.219, 1.534]],
    [[4.619, 2.005]],
];

thickness_clearance = 0.6;
length_clearance = 1.5;
row_gap = 4;              // between A and B

floor_z = 7;
front_depth = 6;          // slot depth at the front row, sloping up to
back_depth = 18;          // at the back row

finger_width = 22;
finger_floor = 2;         // ribs left under the finger channels
a_finger_width = 12;      // narrower than A, so the ribs still hold its ends

gridx = 3;
gridy = 2;
height = 4;

m4_include(lib/gridfinity_base.scad.m4)m4_dnl

bin_width = gridx*42 - 0.5;
bin_depth = gridy*42 - 0.5;
row_pitch = bin_depth / len(rows);
slot_width = parallel_thickness + thickness_clearance;

function row_y(i) = 0.25 + row_pitch*(i + 0.5);
function slot_length(p) = p[0]*inch + length_clearance;

// left end of each slot in a row, with the row centered
function slot_xs(row) =
    let (total = len(row) == 1 ? slot_length(row[0]) : slot_length(row[0]) + row_gap + slot_length(row[1]),
         left = 42*gridx/2 - total/2)
    len(row) == 1 ? [left] : [left, left + slot_length(row[0]) + row_gap];

module slope() {
    rise = back_depth - front_depth;
    run = row_y(len(rows) - 1) - row_y(0);
    translate([-1, row_y(0), floor_z + front_depth])
    rotate([atan(rise/run), 0, 0])
    translate([0, -bin_depth, 0])
    cube([bin_width + 2, 3*bin_depth, height*7]);
}

module slots() {
    for (i = [0 : len(rows) - 1]) {
        row = rows[i];
        xs = slot_xs(row);
        for (j = [0 : len(row) - 1])
            translate([xs[j], row_y(i) - slot_width/2, floor_z])
            cube([slot_length(row[j]), slot_width, height*7]);
    }
}

module finger_channels() {
    translate([42*gridx/2 - finger_width/2, -1, floor_z + finger_floor])
    cube([finger_width, bin_depth + 2, height*7]);

    // A sits off the main channel, so it gets its own through the front wall
    a_center = slot_xs(rows[0])[0] + slot_length(rows[0][0])/2;
    translate([a_center - a_finger_width/2, -1, floor_z + finger_floor])
    cube([a_finger_width, row_y(0) + row_pitch/2 + 1, height*7]);
}

module adjustable_parallels_bin() {
    difference() {
        gridfinity_base(gridx, gridy, height, stacking_lip=false);
        slope();
        slots();
        finger_channels();
    }
}

adjustable_parallels_bin();
