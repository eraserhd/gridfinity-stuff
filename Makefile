ROUTER_TEMPLATE_PARTS = shallow-a shallow-b deep-a deep-b

all_TEMPLATES  = $(wildcard *.scad.m4)
all_SCAD_FILES = $(all_TEMPLATES:.m4=)
all_STL_FILES  = $(filter-out bin-bottom-router-template.stl,$(all_SCAD_FILES:.scad=.stl)) \
                 $(ROUTER_TEMPLATE_PARTS:%=bin-bottom-router-template-%.stl)

all: $(all_SCAD_FILES) $(all_STL_FILES)
.PHONY: all

%.scad: %.scad.m4
	m4 -P $< > $@

%.stl: %.scad
	openscad -o $@ --export-format binstl $<

bin-bottom-router-template-%.stl: bin-bottom-router-template.scad
	openscad -o $@ --export-format binstl -D 'part="$(subst -,_,$*)"' $<

.DELETE_ON_ERROR: .deps/%.deps
.deps/%.m4.deps: %.m4 deps.m4 Makefile
	mkdir -p "$(dir $@)"
	m4 -P -Dm4_TARGET="$(<:%.m4=%)" deps.m4 $< > $@

-include $(all_TEMPLATES:%=.deps/%.deps)
