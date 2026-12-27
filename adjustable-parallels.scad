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

// https://files.printables.com/media/prints/417152/pdfs/417152-gridfinity-specification-b1e2cca5-0872-4816-b0ca-5339e5473e13.pdf

module gridfinity_base(
    gridx,
    gridy,
    height,
    stacking_lip=true,
    solid_height=undef
) {
    x_center_offset = (gridx * 42 - 0.5)/2.0 - 3.75;
    y_center_offset = (gridy * 42 - 0.5)/2.0 - 3.75;
    full_width_height = (is_undef(solid_height) ? height*7 : solid_height) - 2.15 - 1.8 - 0.8;
    empty_height = is_undef(solid_height) ? undef : height*7 - solid_height;
    lip_width = 2.6;
    outside_radius = 3.75;
    inside_radius = outside_radius - lip_width;
    lip_inset = outside_radius + 0.25;

    module layer(gridx, gridy, z, height, bottom_radius, top_radius, r) {
        br = is_undef(bottom_radius) ? r : bottom_radius;
        tr = is_undef(top_radius) ? r : top_radius;
        hull()
        for (x = [4.0, gridx*42.0-4.0])
            for (y = [4.0, gridy*42.0-4.0])
                translate([x,y,z]) cylinder(h=height, r1=br, r2=tr);
    }
    module cell_layer(z, height, bottom_radius, top_radius, r) {
        layer(gridx=1, gridy=1, z=z, height=height, bottom_radius=bottom_radius, top_radius=top_radius, r=r);
    }
    module base_layer(z, height, bottom_radius, top_radius, r) {
        layer(gridx=gridx, gridy=gridy, z=z, height=height, bottom_radius=bottom_radius, top_radius=top_radius, r=r);
    }
    module cell_base() {
        cell_layer(z=0.0, height=0.8, bottom_radius=0.8, top_radius=1.6);
        cell_layer(z=0.8, height=1.8, bottom_radius=1.6, top_radius=1.6);
        cell_layer(z=2.6, height=2.15, bottom_radius=1.6, top_radius=3.75);
    }
    module lip_profile() {
        function roundover_at(angle) = let (
            radius = 0.5,
            x = outside_radius - radius,
            y = 3.69 - radius
        ) [ x + radius * sin(angle), y + radius * cos(angle) ];
        polygon(points=[
            [ outside_radius - lip_width  ,   0 ],
            [ outside_radius - 1.9        , 0.7 ],
            [ outside_radius - 1.9        , 0.7 + 1.8 ],
            for (angle = [-45, -30, 0, 30, 45, 60, 90]) roundover_at(angle),
            [ outside_radius              ,   0 ],
            [ outside_radius - lip_width  ,   0 ]
        ]);
    }
    module lip_side(grids) {
        rotate([90,0,0]) linear_extrude(grids*42.0 - 2 * lip_inset) lip_profile();
        rotate_extrude(angle=90) lip_profile();
    }
    module stacking_lip() {
        translate([gridx*42.0 - lip_inset, gridy*42.0 - lip_inset, height*7]) lip_side(gridy);
        translate([lip_inset, lip_inset, height*7]) rotate([0,0,180]) lip_side(gridy);
        translate([gridx*42.0 - lip_inset, lip_inset, height*7]) rotate([0,0,-90]) lip_side(gridx);
        translate([lip_inset, gridy*42 - lip_inset, height*7]) rotate([0,0,90]) lip_side(gridx);
    }

    module solid_part() {
        for (x = [0:gridx-1])
            for (y = [0:gridy-1])
                translate([x*42.0, y*42.0, 0])
                    cell_base();

        base_layer(z=4.75, height=full_width_height, r=outside_radius);

        if (!is_undef(empty_height)) {
            difference() {
                base_layer(z=solid_height, height=empty_height, r=outside_radius);
                base_layer(z=solid_height, height=empty_height+0.1, r=inside_radius);
            }
        }

        if (stacking_lip) {
            stacking_lip();
        }
    }

    difference() {
        solid_part();
        translate([gridx*42/2, gridy*42/2, height*7]) children();
    }

    if (!is_undef(solid_height)) {
        empty_height = height - solid_height;
    }

}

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
