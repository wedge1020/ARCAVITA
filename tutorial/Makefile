# Builds every example of the tutorial.  Needs v32lua, v32as, packrom, png2vircon (and wav2vircon for ch02) in PATH.
#   make            build all examples (bin/*.v32 in each examples/chNN-* folder)
#   make run        also run them headless in v32sim and write images/ex-*.png (needs v32sim)
#   make links      check the Markdown links and anchors (tools/checklinks.py)
#   make clean      remove obj/ and bin/ in every example
EXAMPLES = ch04-input:input ch05-intmath:intmath ch07-glyphs:glyphs ch08-network:network \
           ch13-save:save ch14-asmpass:asmpass ch15-iso:iso

.PHONY: all run links clean ch02
all: ch02
	@for e in $(EXAMPLES); do \
	  d=$${e%%:*}; n=$${e##*:}; \
	  sh tools/build_example.sh examples/$$d $$n || exit 1; \
	done

# ch02-hello has the build scripts v32lua wrote (Makefile); the chapter explains them
ch02:
	$(MAKE) -C examples/ch02-hello

run: all
	python3 tools/run_examples.py

links:
	python3 tools/checklinks.py .

clean:
	$(MAKE) -C examples/ch02-hello clean
	rm -rf examples/ch*/obj examples/ch*/bin
