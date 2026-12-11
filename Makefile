PYTHON ?= python
VSIM ?= vsim

.PHONY: train export rtlgen verify sim all

train:
	$(PYTHON) python/train.py

export:
	$(PYTHON) python/export.py

rtlgen:
	$(PYTHON) python/gen_rom_data.py

verify:
	$(PYTHON) python/verify.py

sim:
	cd sim && $(VSIM) -c -do run_modelsim.do

all: train export rtlgen verify sim
