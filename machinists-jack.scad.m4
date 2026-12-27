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

m4_include(lib/gridfinity_base.scad.m4)m4_dnl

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
