$fn = 100;

inch = 25.4;

piece_diameter = 0.982*inch;
lip_diameter = 0.748*inch;
lip_depth = 0.060*inch;
handle_diameter = 0.155*inch;
handle_length = 2.948*inch;

clearance = 0.6;
pocket_clearance = 1.0;
pocket_depth = 7;
handle_angle = 10;

gridx = 2;
gridy = 2;
height = 2;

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

top = height*7;
center = [gridx*42/2, gridy*42/2];
pocket_diameter = piece_diameter + pocket_clearance;
corner_offset = (pocket_diameter + 2)/sqrt(2);  // 2mm wall to the center pocket

module pocket() {
    translate([0, 0, top - pocket_depth])
        cylinder(d=pocket_diameter, h=pocket_depth + top);
    translate([0, 0, top - pocket_depth - lip_depth - 0.5])
        cylinder(d=lip_diameter + clearance, h=lip_depth + 1);
}

handle_slot_width = handle_diameter + clearance;
handle_slot_length = handle_length + 2;
cradle_wall = 1.5;
cradle_overhang = 12;    // free end of the handle, to pinch

// left end sunk, right end rising out of the bin to be grabbed
module along_handle() {
    translate([center[0] - handle_slot_length/2, 0.25 + 5.5, top - handle_slot_width])
    rotate([0, -handle_angle, 0])
        children();
}

module handle_slot() {
    along_handle() {
        rotate([0, 90, 0])
            cylinder(d=handle_slot_width, h=handle_slot_length);
        translate([0, -handle_slot_width/2, 0])
            cube([handle_slot_length, handle_slot_width, top]);
    }
}

module handle_cradle() {
    width = handle_slot_width + 2*cradle_wall;
    length = handle_slot_length - cradle_overhang;
    hull() {
        along_handle()
            translate([0, -width/2, -handle_slot_width/2 - cradle_wall])
            cube([length, width, handle_slot_width/2 + cradle_wall]);
        translate([center[0] - handle_slot_length/2, 0.25 + 5.5 - width/2, top - 1])
            cube([length*cos(handle_angle), width, 1]);
    }
}

module machinists_jack_bin() {
    difference() {
        union() {
            gridfinity_base(gridx, gridy, height, stacking_lip=false);
            handle_cradle();
        }
        translate(center) {
            pocket();
            for (x = [-1, 1], y = [-1, 1])
                translate([x*corner_offset, y*corner_offset]) pocket();
        }
        handle_slot();
    }
}

machinists_jack_bin();
