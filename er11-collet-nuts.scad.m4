$fn = 50;

// ER11 "A" nut: 19mm across, M13x0.75 thread; it sits threads-down on a peg
nut_diameter = 19;
peg_diameter = 11;
peg_height = 4;
peg_chamfer = 1;

height = 1;

m4_include(lib/gridfinity_base.scad.m4)m4_dnl

spacing = (42 - 0.5)/2;

module peg() {
    cylinder(d=peg_diameter, h=peg_height - peg_chamfer);
    translate([0, 0, peg_height - peg_chamfer])
        cylinder(d1=peg_diameter, d2=peg_diameter - 2*peg_chamfer, h=peg_chamfer);
}

module er11_collet_nuts_bin() {
    gridfinity_base(1, 1, height, stacking_lip=false);
    for (x = [0, 1], y = [0, 1])
        translate([0.25 + spacing*(x + 0.5), 0.25 + spacing*(y + 0.5), height*7])
        peg();
}

er11_collet_nuts_bin();
