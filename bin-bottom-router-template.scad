// Router templates for cutting Gridfinity feet into the bottom of a bin blank
// with a pointed 90 degree straight bit and a guide bushing.
//
// Route all four templates in order: shallow_a, shallow_b, deep_a, deep_b.
// With each, go around every island keeping the bushing against it, then
// sweep everywhere else the bushing can reach, especially the grid
// intersections.  The bit can't overcut anywhere the bushing fits.
//
// Bit depth is set once: the tip sticks out template_thickness + 5.0mm past
// the router base (11.0mm by default; see the echo output).  Better, measure
// a printed deep template and add 5.0mm to that.  The shallow templates are
// thicker by the difference in tip depth, so they need no adjustment.
//
// Print with 0.2mm layers, including the first layer.  Thicknesses land on
// layer boundaries, so the 0.8125mm difference prints as 0.8mm; coarser
// layers can be off by most of a layer.
//
// The blank is cut to final size, held in a vise, and every template locates
// on the same two adjacent edges.  Break the lower 0.8mm chamfer by hand.

// Which template to render, or a simulation of the routed bin to check fit
part = "shallow_a"; // [shallow_a, shallow_b, deep_a, deep_b, routed_bin, excess]
rows = 4;
cols = 6;
bit_diameter = 3.175;
bushing_od = 7.9375;
// Thickness of the deep templates
template_thickness = 6;
bridge_width = 6;
frame_width = 15;
// How far the locating lips hang below the blank's surface
lip_depth = 25;
// Gap between the deepest cut and the lip brackets
lip_clearance = 2;
// Blank height for the routed_bin simulation
bin_height = 10;

// https://files.printables.com/media/prints/417152/pdfs/417152-gridfinity-specification-b1e2cca5-0872-4816-b0ca-5339e5473e13.pdf
function pitch() = 42;
function clearance() = 0.25;
function foot_top_half() = pitch()/2 - clearance();
function foot_top_radius() = 3.75;
function lower_chamfer() = 0.8;
function vertical_height() = 1.8;
function upper_chamfer() = 2.15;
function foot_height() = lower_chamfer() + vertical_height() + upper_chamfer();

function blank_size(rows, cols) = [pitch()*cols, pitch()*rows] - 2*[clearance(), clearance()];
function cell_center(i, j) = [pitch()*i, pitch()*j] + [foot_top_half(), foot_top_half()];

// The bushing can't follow a path arc tighter than its own radius, so the
// foot's corners grow by the shortfall.
function extra_corner_radius(bit_diameter, bushing_od) =
    max(0, bushing_od/2 - (foot_top_radius() - upper_chamfer() + bit_diameter/2));
function corner_center(bit_diameter, bushing_od) =
    foot_top_half() - foot_top_radius() - extra_corner_radius(bit_diameter, bushing_od);

// The shallow pass cuts the vertical wall and the lower part of the upper
// chamfer.  The deep pass continues the chamfer to the grid line, where the
// paths of neighboring feet meet, so nothing is left between them.
function path_half(pass, bit_diameter) =
    pass == "shallow" ? foot_top_half() - upper_chamfer() + bit_diameter/2
                      : pitch()/2;
function path_radius(pass, bit_diameter, bushing_od) =
    path_half(pass, bit_diameter) - corner_center(bit_diameter, bushing_od);
function tip_depth(pass, bit_diameter) =
    pass == "shallow" ? lower_chamfer() + vertical_height() + bit_diameter/2
                      : foot_height() + clearance();
function thickness(pass, bit_diameter, template_thickness) =
    template_thickness + tip_depth("deep", bit_diameter) - tip_depth(pass, bit_diameter);
function margin(bushing_od, frame_width) =
    pitch()/2 - foot_top_half() + bushing_od/2 + frame_width;

function distance_to_multiple(u, m) = abs(u - m*round(u/m));

// A bushing centered at p can't pass a bridge.
function blocked(p, bridges, bridge_width, bushing_od) =
    let (reach = bridge_width/2 + bushing_od/2)
    bridges == "a"
        ? min(distance_to_multiple(p.x - foot_top_half(), pitch()),
              distance_to_multiple(p.y - foot_top_half(), pitch())) < reach
        : min(distance_to_multiple(p.x - p.y, pitch()),
              distance_to_multiple(p.x + p.y + 2*clearance(), pitch())) / sqrt(2) < reach;

function runs(flags, i=0, start=undef) =
    i == len(flags)
        ? (is_undef(start) ? [] : [[start, i-1]])
        : flags[i]
            ? runs(flags, i+1, is_undef(start) ? i : start)
            : concat(is_undef(start) ? [] : [[start, i-1]], runs(flags, i+1));

function rotate_point(p, angle) = [p.x*cos(angle) - p.y*sin(angle), p.x*sin(angle) + p.y*cos(angle)];

module check_geometry(bit_diameter, bushing_od, bridge_width) {
    assert(bushing_od > bit_diameter, "bushing must clear the bit");
    assert(bit_diameter/2 <= upper_chamfer(), "bit point is taller than the upper chamfer");

    reach = bridge_width/2 + bushing_od/2;
    side_half = path_half("shallow", bit_diameter);
    assert(side_half - reach*sqrt(2) > reach, "A and B bridges block overlapping parts of the path");

    inset = pitch()/2 - corner_center(bit_diameter, bushing_od);
    assert(inset*sqrt(2) <= path_radius("shallow", bit_diameter, bushing_od) + bushing_od/2,
           "template would have loose pieces at grid intersections");
}

module rounded_square(half, radius) {
    if (radius > 0)
        offset(r=radius) square(2*(half - radius), center=true);
    else
        square(2*half, center=true);
}

module each_cell(rows, cols) {
    for (i = [0:cols-1], j = [0:rows-1])
        translate(cell_center(i, j)) children();
}

module outline(rows, cols, bushing_od, frame_width) {
    m = margin(bushing_od, frame_width);
    translate([-m, -m]) square(blank_size(rows, cols) + 2*[m, m]);
}

module channels(pass, rows, cols, bit_diameter, bushing_od) {
    half = path_half(pass, bit_diameter);
    radius = path_radius(pass, bit_diameter, bushing_od);
    each_cell(rows, cols)
        difference() {
            rounded_square(half + bushing_od/2, radius + bushing_od/2);
            rounded_square(half - bushing_od/2, max(0, radius - bushing_od/2));
        }
}

module bridges(bridges, rows, cols, bridge_width, bushing_od, frame_width) {
    long = 2*margin(bushing_od, frame_width) + pitch()*max(rows, cols);
    intersection() {
        outline(rows, cols, bushing_od, frame_width);
        if (bridges == "a") {
            for (i = [0:cols-1])
                translate([cell_center(i, 0).x - bridge_width/2, -long/2]) square([bridge_width, 2*long]);
            for (j = [0:rows-1])
                translate([-long/2, cell_center(0, j).y - bridge_width/2]) square([2*long, bridge_width]);
        } else {
            for (i = [0:cols], j = [0:rows])
                translate(cell_center(i, j) - [pitch()/2, pitch()/2])
                    for (angle = [45, -45])
                        rotate(angle) square([pitch()*sqrt(2), bridge_width], center=true);
        }
    }
}

module template_2d(pass, bridges, rows, cols, bit_diameter, bushing_od, bridge_width, frame_width) {
    difference() {
        outline(rows, cols, bushing_od, frame_width);
        channels(pass, rows, cols, bit_diameter, bushing_od);
    }
    bridges(bridges, rows, cols, bridge_width, bushing_od, frame_width);
}

// Hangs below the frame and drops under the cut zone before reaching in to
// touch the blank's side face at x = 0.  The reach is angled 45 degrees so it
// prints upside-down without supports.
module lip(length, bit_diameter, bushing_od, frame_width, lip_depth, lip_clearance) {
    m = margin(bushing_od, frame_width);
    reach = m - frame_width;
    ledge = tip_depth("deep", bit_diameter) + lip_clearance;
    translate([0, length - m, 0]) rotate([90, 0, 0]) linear_extrude(length)
        polygon([
            [-m, 0],
            [-reach, 0],
            [-reach, -ledge],
            [0, -ledge - reach],
            [0, -lip_depth],
            [-m, -lip_depth]
        ]);
}

module lips(rows, cols, bit_diameter, bushing_od, frame_width, lip_depth, lip_clearance) {
    size = blank_size(rows, cols) + 2*[1, 1]*margin(bushing_od, frame_width);
    lip(size.y, bit_diameter, bushing_od, frame_width, lip_depth, lip_clearance);
    mirror([1, -1, 0]) lip(size.x, bit_diameter, bushing_od, frame_width, lip_depth, lip_clearance);
}

// Printed router face down, lips up.
module template(pass, bridges, rows, cols, bit_diameter, bushing_od, template_thickness, bridge_width, frame_width, lip_depth, lip_clearance) {
    t = thickness(pass, bit_diameter, template_thickness);
    translate([0, 0, t]) rotate([180, 0, 0]) {
        linear_extrude(t) template_2d(pass, bridges, rows, cols, bit_diameter, bushing_od, bridge_width, frame_width);
        lips(rows, cols, bit_diameter, bushing_od, frame_width, lip_depth, lip_clearance);
    }
}

// Circumscribed, so the simulated cut is never smaller than the real one.
module bit(tip, bit_diameter) {
    r = bit_diameter/2 / cos(180/$fn);
    translate([0, 0, -1]) cylinder(h = tip - bit_diameter/2 + 1, r = r);
    translate([0, 0, tip - bit_diameter/2]) cylinder(h = bit_diameter/2, r1 = r, r2 = 0);
}

module sweep(points, tip, bit_diameter) {
    hull() for (p = points) translate(p) bit(tip, bit_diameter);
}

// The path around one foot, as four straight sides and four corner arcs,
// with only the stretches the bushing can reach.
module foot_cut(pass, bridges, center, bit_diameter, bushing_od, bridge_width) {
    half = path_half(pass, bit_diameter);
    radius = path_radius(pass, bit_diameter, bushing_od);
    c = corner_center(bit_diameter, bushing_od);
    tip = tip_depth(pass, bit_diameter);
    side_steps = ceil(2*c / 0.5);
    arc_steps = 12;
    for (quadrant = [0:3]) {
        angle = 90*quadrant;
        side = [for (k = [0:side_steps]) center + rotate_point([half, -c + 2*c*k/side_steps], angle)];
        arc = [for (k = [0:arc_steps]) center + rotate_point([c, c] + radius*[cos(90*k/arc_steps), sin(90*k/arc_steps)], angle)];
        for (piece = [side, arc]) {
            flags = [for (p = piece) !blocked(p, bridges, bridge_width, bushing_od)];
            for (run = runs(flags))
                if (piece == side)
                    sweep([piece[run[0]], piece[run[1]]], tip, bit_diameter);
                else if (run[0] == run[1])
                    sweep([piece[run[0]]], tip, bit_diameter);
                else
                    for (k = [run[0]:run[1]-1]) sweep([piece[k], piece[k+1]], tip, bit_diameter);
        }
    }
}

// The corner arcs of neighboring feet don't meet, so the bushing also has to
// sweep the area between each corner arc and the grid intersection.
module intersection_cut(pass, bridges, i, j, rows, cols, bit_diameter, bushing_od, bridge_width) {
    p = cell_center(i, j) - [pitch()/2, pitch()/2];
    c = corner_center(bit_diameter, bushing_od);
    radius = path_radius(pass, bit_diameter, bushing_od);
    tip = tip_depth(pass, bit_diameter);
    arc_steps = 12;
    for (ci = [max(0, i-1):min(cols-1, i)], cj = [max(0, j-1):min(rows-1, j)]) {
        center = cell_center(ci, cj);
        s = [sign(p.x - center.x), sign(p.y - center.y)];
        arc = [for (k = [0:arc_steps])
            let (q = [c, c] + radius*[cos(90*k/arc_steps), sin(90*k/arc_steps)])
            center + [s.x*q.x, s.y*q.y]];
        on_grid_lines = [center + [s.x*pitch()/2, s.y*c], center + [s.x*c, s.y*pitch()/2]];
        triangles = concat(
            [for (k = [0:arc_steps-1]) [p, arc[k], arc[k+1]]],
            [[p, on_grid_lines[0], arc[0]], [p, on_grid_lines[1], arc[arc_steps]]]
        );
        for (t = triangles)
            if (len([for (q = t) if (blocked(q, bridges, bridge_width, bushing_od)) q]) == 0)
                sweep(t, tip, bit_diameter);
    }
}

// Upright: bin bottom at z = 0, the bit cuts upward.
module routed_bin(rows, cols, bit_diameter, bushing_od, bridge_width, bin_height) {
    difference() {
        cube([each blank_size(rows, cols), bin_height]);
        for (pass = ["shallow", "deep"], bridges = ["a", "b"]) {
            for (i = [0:cols-1], j = [0:rows-1])
                foot_cut(pass, bridges, cell_center(i, j), bit_diameter, bushing_od, bridge_width);
            for (i = [0:cols], j = [0:rows])
                intersection_cut(pass, bridges, i, j, rows, cols, bit_diameter, bushing_od, bridge_width);
        }
    }
}

// Inscribed, so the envelope is never larger than the spec.
module spec_foot(tolerance) {
    module layer(z, height, bottom_radius, top_radius) {
        inset = foot_top_half() - foot_top_radius();
        hull() for (x = [-inset, inset], y = [-inset, inset])
            translate([x, y, z]) cylinder(h = height, r1 = bottom_radius + tolerance, r2 = top_radius + tolerance);
    }
    straight_radius = foot_top_radius() - upper_chamfer();
    hull() {
        layer(lower_chamfer() - 1, vertical_height() + 1, straight_radius, straight_radius);
        layer(lower_chamfer() + vertical_height(), upper_chamfer(), straight_radius, foot_top_radius());
        layer(foot_height(), 1, foot_top_radius(), foot_top_radius());
    }
}

// Material left by the routing that a spec foot doesn't have; should render
// empty.  The lower chamfer is excluded because it's done by hand.
module excess(rows, cols, bit_diameter, bushing_od, bridge_width, bin_height) {
    difference() {
        intersection() {
            routed_bin(rows, cols, bit_diameter, bushing_od, bridge_width, bin_height);
            translate([-1, -1, lower_chamfer()])
                cube([each blank_size(rows, cols) + [2, 2], foot_height() - lower_chamfer()]);
        }
        each_cell(rows, cols) spec_foot(tolerance = 0.01);
    }
}

module router_template(part, rows, cols, bit_diameter, bushing_od, template_thickness, bridge_width, frame_width, lip_depth, lip_clearance, bin_height) {
    $fn = 48;
    check_geometry(bit_diameter, bushing_od, bridge_width);
    echo(bit_protrusion_below_router_base = template_thickness + tip_depth("deep", bit_diameter));
    echo(shallow_template_thickness = thickness("shallow", bit_diameter, template_thickness));
    echo(deep_template_thickness = thickness("deep", bit_diameter, template_thickness));
    echo(extra_corner_radius = extra_corner_radius(bit_diameter, bushing_od));

    if (part == "routed_bin")
        routed_bin(rows, cols, bit_diameter, bushing_od, bridge_width, bin_height);
    else if (part == "excess")
        excess(rows, cols, bit_diameter, bushing_od, bridge_width, bin_height);
    else {
        pass = part == "shallow_a" || part == "shallow_b" ? "shallow" : "deep";
        bridges = part == "shallow_a" || part == "deep_a" ? "a" : "b";
        template(pass, bridges, rows, cols, bit_diameter, bushing_od, template_thickness, bridge_width, frame_width, lip_depth, lip_clearance);
    }
}

router_template(
    part = part,
    rows = rows,
    cols = cols,
    bit_diameter = bit_diameter,
    bushing_od = bushing_od,
    template_thickness = template_thickness,
    bridge_width = bridge_width,
    frame_width = frame_width,
    lip_depth = lip_depth,
    lip_clearance = lip_clearance,
    bin_height = bin_height
);
