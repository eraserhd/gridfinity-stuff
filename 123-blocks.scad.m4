$fn = 50;

inch = 25.4;

// laid on a 1x3 face, so they stand 2" tall
block_width = 1*inch;
block_length = 3*inch;
block_count = 4;
clearance = 1;

floor_z = 7;

gridx = 3;
gridy = 2;
height = 3;

m4_include(lib/gridfinity_base.scad.m4)m4_dnl

pocket_width = block_width + clearance;
pocket_length = block_length + clearance;
x_space = (gridx*42 - 0.5 - block_count*pocket_width)/(block_count + 1);
y_space = (gridy*42 - 0.5 - pocket_length)/2;

module blocks_bin() {
    difference() {
        gridfinity_base(gridx, gridy, height, stacking_lip=false);

        for (i = [0 : block_count - 1])
            translate([0.25 + x_space + i*(pocket_width + x_space), 0.25 + y_space, floor_z])
            cube([pocket_width, pocket_length, height*7]);
    }
}

blocks_bin();
