$fn = 100;

inch = 25.4;

piece_diameter = 0.982*inch;
lip_diameter = 0.748*inch;
lip_depth = 0.060*inch;
handle_diameter = 0.155*inch;
handle_length = 2.948*inch;

clearance = 0.6;
pocket_depth = 7;
finger_width = 12;       // narrow enough to miss the corner pockets

gridx = 2;
gridy = 2;
height = 2;

m4_include(lib/gridfinity_base.scad.m4)m4_dnl

top = height*7;
center = [gridx*42/2, gridy*42/2];
pocket_diameter = piece_diameter + clearance;
corner_offset = (pocket_diameter + 2)/sqrt(2);  // 2mm wall to the center pocket

module pocket() {
    translate([0, 0, top - pocket_depth])
        cylinder(d=pocket_diameter, h=pocket_depth + 1);
    translate([0, 0, top - pocket_depth - lip_depth - 0.5])
        cylinder(d=lip_diameter + clearance, h=lip_depth + 1);
}

module handle_slot() {
    slot_width = handle_diameter + clearance;
    y = 0.25 + 5.5;
    translate([center[0], y, top - slot_width]) {
        rotate([0, 90, 0])
            cylinder(d=slot_width, h=handle_length + 2, center=true);
        translate([-(handle_length + 2)/2, -slot_width/2, 0])
            cube([handle_length + 2, slot_width, slot_width + 1]);
        translate([-finger_width/2, -y - 1, 0])
            cube([finger_width, y + 1 + slot_width/2, slot_width + 1]);
    }
}

module machinists_jack_bin() {
    difference() {
        gridfinity_base(gridx, gridy, height, stacking_lip=false);
        translate(center) {
            pocket();
            for (x = [-1, 1], y = [-1, 1])
                translate([x*corner_offset, y*corner_offset]) pocket();
        }
        handle_slot();
    }
}

machinists_jack_bin();
