# remove half-dones
.DELETE_ON_ERROR:

# keep intermediates 
.SECONDARY:

ifeq ($(shell uname),Darwin)
MD5_CMD := md5 -q
JMC_CMD := jmc/osx/jmc_cli
SED_CMD := gsed
else
MD5_CMD := md5sum
JMC_CMD := jmc/linux/jmc_cli
SED_CMD := sed
endif

##############################################################################
# Foreign Region Includes
# Each region is defined in a separate file under regions/
# See regions/README.md for how to add new regions
##############################################################################
include regions/common.mk
include regions/fujisan.mk
include regions/nikko_oze.mk
include regions/kumano_kodo.mk
include regions/yakushima.mk
include regions/shikoku.mk
include regions/annapurna.mk
include regions/kashmir.mk
include regions/elbrus.mk
include regions/alps_core.mk
include regions/alps_eastern.mk
include regions/alps_western.mk
include regions/alps_fareast.mk
include regions/chuo_alps.mk
include regions/kita_alps.mk
include regions/hong_kong.mk
include regions/minami_alps.mk
include regions/jeju.mk

##############################################################################
# Main Targets
##############################################################################
.PHONY: all taiwan-all clean distclean
all: taiwan-all kumano_kodo-all annapurna-all kashmir-all
taiwan-all: taiwan-hgts taiwan-contour taiwan-contour-mix taiwan-lite-contour-mix

# Taiwan aliases
taiwan-hgts: taiwan-hgts-2027
taiwan-contour: taiwan-contour-2027
taiwan-contour-mix: taiwan-contour-mix-2027
taiwan-lite-contour-mix: taiwan-lite-contour-mix-2027

# Precious untracked paths that clean/distclean must NEVER delete:
#   /.*  = every top-level hidden file/dir (.claude, .idea, .vscode, .venv, ...)
#          Build-state markers (.unzip, .*-hgt, moi-2025/.hgt) live in subdirs,
#          so they are NOT matched here and still get cleaned.
KEEP_TOOLS := -e '/.*'

# Downloaded source data PRESERVED by `make clean` (re-fetch is expensive):
#   - /downloads/**/*.zip : OSM land-polygons archive (only true network
#                           download; its unzipped folder and *-sealand.pbf are
#                           regenerated, so they are treated as build files)
#   - *.7z / *.7z.NNN     : source archives (ALOS DSM tiles, MOI DTM data),
#                           including newly fetched tiles not yet committed to git
KEEP_DOWNLOADS := -e '/downloads/**/*.zip' -e '*.7z' -e '*.7z.[0-9][0-9][0-9]'

# Remove generated build files; keep tool/config dirs and downloaded source data
clean:
	git clean -fdx $(KEEP_TOOLS) $(KEEP_DOWNLOADS)

# Remove build files AND downloads; still keep tool/config dirs
distclean:
	git clean -fdx $(KEEP_TOOLS)

DESTDIR ?= drops

.PHONY: drops
drops: $(DESTDIR)/.drops
$(DESTDIR)/.drops: ele_taiwan_10_100_500-2025.pbf ele_taiwan_10_100_500_mix-2025.pbf ele_taiwan_20_100_500_mix-2025.pbf moi-2025/output/hgtmix.zip moi-2025/output/hgt90.zip
	mkdir -p $(DESTDIR)/
	osmconvert ele_taiwan_10_100_500-2025.pbf -o=$(DESTDIR)/ele_taiwan_10_100_500-2025.o5m
	cd $(DESTDIR) && $(MD5_CMD) ele_taiwan_10_100_500-2025.o5m | cut -d' ' -f1 > ele_taiwan_10_100_500-2025.o5m.md5
	osmconvert ele_taiwan_10_100_500_mix-2025.pbf -o=$(DESTDIR)/ele_taiwan_10_50_100_500_marker-2025.o5m
	cd $(DESTDIR) && $(MD5_CMD) ele_taiwan_10_50_100_500_marker-2025.o5m | cut -d' ' -f1 > ele_taiwan_10_50_100_500_marker-2025.o5m.md5
	osmconvert ele_taiwan_20_100_500_mix-2025.pbf -o=$(DESTDIR)/ele_taiwan_20_100_500_marker-2025.o5m
	cd $(DESTDIR) && $(MD5_CMD) ele_taiwan_20_100_500_marker-2025.o5m | cut -d' ' -f1 > ele_taiwan_20_100_500_marker-2025.o5m.md5
	cp moi-2025/hgt*.zip $(DESTDIR)
	cd $(DESTDIR) && $(MD5_CMD) hgtmix.zip | cut -d' ' -f1 > hgtmix.zip.md5
	cd $(DESTDIR) && $(MD5_CMD) hgt90.zip | cut -d' ' -f1 > hgt90.zip.md5
	touch $@

.PHONY: taiwan-hgts-2027
taiwan-hgts-2027: moi-2027/.hgt
# Each DEM goes from its own grid to the HGT grid in one cubic step
HGT_DEMS_2027 := \
  moi-2026/taiwan16_20m-native0.tif moi-2025/penghu-native0.tif moi-2026/kinmen-native0.tif \
  aw3d30-4.1/matsu-zero.tif aw3d30-4.1/n3islets-zero.tif aw3d30-4.1/wuqiu-zero.tif
HGT_TILES_2027 := \
  N21E120 N21E121 N22E120 N22E121 N23E119 N23E120 N23E121 N24E118 N24E119 \
  N24E120 N24E121 N25E119 N25E121 N25E122 N26E119 N26E120
moi-2027/.hgt: moi-2027/hgtmix.zip moi-2027/hgt90.zip
	touch $@
moi-2027/hgtmix.zip: HGT_SAMPLES = 3601
moi-2027/hgtmix.zip: HGT_NAME = 30m
moi-2027/hgt90.zip: HGT_SAMPLES = 1201
moi-2027/hgt90.zip: HGT_NAME = 90m
moi-2027/hgtmix.zip moi-2027/hgt90.zip: moi-2027/%.zip: $(HGT_DEMS_2027) precompiled/%-void.zip moi-2027/parts.md tools/dem2hgt.py
	rm -rf moi-2027/output-$* $@
	python3 tools/dem2hgt.py -s $(HGT_SAMPLES) -t '$(HGT_TILES_2027)' -o moi-2027/output-$* $(HGT_DEMS_2027)
	echo '# Taiwan HGT $(HGT_NAME) (v2027)' > moi-2027/output-$*/VERSION
	cat moi-2027/parts.md >> moi-2027/output-$*/VERSION
	cd moi-2027/output-$* && \
		7z x -tzip ../../precompiled/$*-void.zip && \
		7z a -tzip ../$*.zip *.hgt VERSION
	rm -rf moi-2027/output-$*


.PHONY: taiwan-hgts-2026
taiwan-hgts-2026: moi-2026/.hgt
moi-2026/.hgt: moi-2026/taiwan16_20m-zero.tif moi-2025/penghu-zero.tif moi-2026/kinmen-zero.tif aw3d30-4.1/matsu-zero.tif aw3d30-4.1/n3islets-zero.tif aw3d30-4.1/wuqiu-zero.tif
	rm -rf moi-2026/input moi-2026/output
	mkdir -p moi-2026/input moi-2026/output
	cd moi-2026/input && \
		ln -sf ../taiwan16_20m-zero.tif N025E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N024E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N024E120_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N023E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N023E120_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N022E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N022E120_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N021E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N021E120_AVE_DSM.tif && \
		ln -sf ../../moi-2025/penghu-zero.tif N023E119_AVE_DSM.tif && \
		ln -sf ../kinmen-zero.tif N024E118_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/matsu-zero.tif N026E120_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/matsu-zero.tif N026E119_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/matsu-zero.tif N025E119_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/n3islets-zero.tif N025E122_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/wuqiu-zero.tif N024E119_AVE_DSM.tif
	cd moi-2026 && \
		../tools/aw3d2srtm30.sh && \
		echo '# Taiwan HGT 30m (v2026)' > output/VERSION && \
		cat parts.md >> output/VERSION
	cd moi-2026/output && \
		7z x -tzip ../../precompiled/hgtmix-void.zip && \
		7z a -tzip ../hgtmix.zip *.hgt VERSION && \
		rm *
	cd moi-2026 && \
		../tools/aw3d2srtm90.sh && \
		echo '# Taiwan HGT 90m (v2026)' > output/VERSION && \
		cat parts.md >> output/VERSION
	cd moi-2026/output && \
		7z x -tzip ../../precompiled/hgt90-void.zip && \
		7z a -tzip ../hgt90.zip *.hgt VERSION && \
		rm *
	rm -rf moi-2026/input moi-2026/output
	touch $@


.PHONY: taiwan-hgts-2025
taiwan-hgts-2025: moi-2025/.hgt
moi-2025/.hgt: moi-2025/taiwan16_20m-zero.tif moi-2025/penghu-zero.tif moi-2025/kinmen-zero.tif aw3d30-4.1/matsu-zero.tif aw3d30-4.1/n3islets-zero.tif aw3d30-4.1/wuqiu-zero.tif
	rm -rf moi-2025/input moi-2025/output
	mkdir -p moi-2025/input moi-2025/output
	cd moi-2025/input && \
		ln -sf ../taiwan16_20m-zero.tif N025E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N024E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N024E120_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N023E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N023E120_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N022E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N022E120_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N021E121_AVE_DSM.tif && \
		ln -sf ../taiwan16_20m-zero.tif N021E120_AVE_DSM.tif && \
		ln -sf ../penghu-zero.tif N023E119_AVE_DSM.tif && \
		ln -sf ../kinmen-zero.tif N024E118_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/matsu-zero.tif N026E120_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/matsu-zero.tif N026E119_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/matsu-zero.tif N025E119_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/n3islets-zero.tif N025E122_AVE_DSM.tif && \
		ln -sf ../../aw3d30-4.1/wuqiu-zero.tif N024E119_AVE_DSM.tif
	cd moi-2025 && \
		../tools/aw3d2srtm30.sh && \
		echo '# Taiwan HGT 30m (v2025)' > output/VERSION && \
		cat parts.md >> output/VERSION
	cd moi-2025/output && \
		7z x -tzip ../../precompiled/hgtmix-void.zip && \
		7z a -tzip ../hgtmix.zip *.hgt VERSION && \
		rm *
	cd moi-2025 && \
		../tools/aw3d2srtm90.sh && \
		echo '# Taiwan HGT 90m (v2025)' > output/VERSION && \
		cat parts.md >> output/VERSION
	cd moi-2025/output && \
		7z x -tzip ../../precompiled/hgt90-void.zip && \
		7z a -tzip ../hgt90.zip *.hgt VERSION && \
		rm *
	rm -rf moi-2025/input moi-2025/output
	touch $@


# Note: HGT generation macros and rules for foreign regions are now in
# regions/common.mk and regions/<region>.mk files


# Note: Foreign region nodata0.tif rules are now generated by
# the define-foreign-region macro in regions/<region>.mk files


OUTPUTS=-ot Float64 -co compress=LZW -of GTiff
NODATA_VALUE=-999
WORKING_TYPE=Float64

GDALWARP_WGS84_OPTIONS = \
	-dstnodata $(NODATA_VALUE) \
	-r bilinear \
	-wt $(WORKING_TYPE) \
	-t_srs 'EPSG:4326'

PHYGHT_OPTIONS = \
	--no-zero-contour \
	--jobs=8 \
	--osm-version=0.6 \
	--start-node-id=1 \
	--start-way-id=1 \
	--max-nodes-per-tile=0 \
	--max-nodes-per-way=2000 \
	--void-range-max=-50


LAND_POLYGONS_DIR := downloads/land-polygons
LAND_POLYGONS_URL := https://osmdata.openstreetmap.de/download/land-polygons-split-4326.zip

##
## Sea and Land
##
$(LAND_POLYGONS_DIR)/land-polygons-split-4326.zip:
	mkdir -p $(LAND_POLYGONS_DIR)
	wget -nv -P $(LAND_POLYGONS_DIR) $(LAND_POLYGONS_URL)

$(LAND_POLYGONS_DIR)/.unzip: $(LAND_POLYGONS_DIR)/land-polygons-split-4326.zip
	cd $(LAND_POLYGONS_DIR) && unzip -o land-polygons-split-4326.zip
	touch $@

# Note: Foreign region sealand rules are now generated by
# the define-foreign-region macro in regions/<region>.mk files

# Taiwan sealand (not a foreign region)
$(LAND_POLYGONS_DIR)/taiwan-sealand.pbf: $(LAND_POLYGONS_DIR)/.unzip
	./tools/sealand-creator.sh -l 118.0000 -r 123.0348 -b 20.62439 -t 26.70665 -n taiwan

##
## Outputs
##
# Note: Foreign region output rules (ele_*_10_100_500.pbf, ele_*_10_100_500_mix.pbf)
# are now generated by the define-foreign-region macro in regions/<region>.mk files


.PHONY: taiwan-contour-2027
taiwan-contour-2027: ele_taiwan_10_100_500-2027.pbf
ele_taiwan_10_100_500-2027.pbf: \
  moi-2026/taiwan16_10m-gdal_10_100_500.pbf \
  moi-2025/penghu_10m-gdal_10_100_500.pbf \
  moi-2026/kinmen_10m-gdal_10_100_500.pbf \
  aw3d30-4.1/matsu-gdal_10_100_500.pbf \
  aw3d30-4.1/n3islets-gdal_10_100_500.pbf \
  aw3d30-4.1/wuqiu-gdal_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2026
taiwan-contour-2026: ele_taiwan_10_100_500-2026.pbf
ele_taiwan_10_100_500-2026.pbf: \
  moi-2026/taiwan16_15m-pygm_10_100_500.pbf \
  moi-2025/penghu-pygm_10_100_500.pbf \
  moi-2026/kinmen-pygm_10_100_500.pbf \
  aw3d30-4.1/matsu-pygm_10_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_10_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2025
taiwan-contour-2025: ele_taiwan_10_100_500-2025.pbf
ele_taiwan_10_100_500-2025.pbf: \
  moi-2025/taiwan16_15m-pygm_10_100_500.pbf \
  moi-2025/penghu-pygm_10_100_500.pbf \
  moi-2025/kinmen-pygm_10_100_500.pbf \
  aw3d30-4.1/matsu-pygm_10_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_10_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2024
taiwan-contour-2024: ele_taiwan_10_100_500-2024.pbf
ele_taiwan_10_100_500-2024.pbf: \
  moi-2024/taiwan16_15m-pygm_10_100_500.pbf \
  moi-2019/penghu-pygm_10_100_500.pbf \
  moi-2019/kinmen-pygm_10_100_500.pbf \
  aw3d30-4.1/matsu-pygm_10_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_10_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2023
taiwan-contour-2023: ele_taiwan_10_100_500-2023.pbf
ele_taiwan_10_100_500-2023.pbf: \
  moi-2022/taiwan16_15m-pygm_10_100_500.pbf \
  moi-2019/penghu-pygm_10_100_500.pbf \
  moi-2019/kinmen-pygm_10_100_500.pbf \
  aw3d30-3.1/matsu-pygm_10_100_500.pbf \
  aw3d30-3.1/n3islets-pygm_10_100_500.pbf \
  aw3d30-3.1/wuqiu-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2027
taiwan-contour-mix-2027: ele_taiwan_10_100_500_mix-2027.pbf
ele_taiwan_10_100_500_mix-2027.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2026/taiwan16_10m-gdal_10_50_100_500.pbf \
  moi-2025/penghu_10m-gdal_10_50_100_500.pbf \
  moi-2026/kinmen_10m-gdal_10_50_100_500.pbf \
  aw3d30-4.1/matsu-gdal_10_50_100_500.pbf \
  aw3d30-4.1/n3islets-gdal_10_50_100_500.pbf \
  aw3d30-4.1/wuqiu-gdal_10_50_100_500.pbf \
  moi-2026/taiwan16_10m-marker-gdal.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2026
taiwan-contour-mix-2026: ele_taiwan_10_100_500_mix-2026.pbf
ele_taiwan_10_100_500_mix-2026.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2026/taiwan16_15m-pygm_10_50_100_500.pbf \
  moi-2025/penghu-pygm_10_50_100_500.pbf \
  moi-2026/kinmen-pygm_10_50_100_500.pbf \
  aw3d30-4.1/matsu-pygm_10_50_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_10_50_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_10_50_100_500.pbf \
  moi-2026/taiwan16_20m-marker-pygms.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2025
taiwan-contour-mix-2025: ele_taiwan_10_100_500_mix-2025.pbf
ele_taiwan_10_100_500_mix-2025.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2025/taiwan16_15m-pygm_10_50_100_500.pbf \
  moi-2025/penghu-pygm_10_50_100_500.pbf \
  moi-2025/kinmen-pygm_10_50_100_500.pbf \
  aw3d30-4.1/matsu-pygm_10_50_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_10_50_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_10_50_100_500.pbf \
  moi-2025/taiwan16_20m-marker-pygms.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2024
taiwan-contour-mix-2024: ele_taiwan_10_100_500_mix-2024.pbf
ele_taiwan_10_100_500_mix-2024.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2024/taiwan16_15m-pygm_10_50_100_500.pbf \
  moi-2019/penghu-pygm_10_50_100_500.pbf \
  moi-2019/kinmen-pygm_10_50_100_500.pbf \
  aw3d30-4.1/matsu-pygm_10_50_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_10_50_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_10_50_100_500.pbf \
  moi-2024/taiwan16_20m-marker-pygms.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2023
taiwan-contour-mix-2023: ele_taiwan_10_100_500_mix-2023.pbf
ele_taiwan_10_100_500_mix-2023.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2022/taiwan16_15m-pygm_10_50_100_500.pbf \
  moi-2019/penghu-pygm_10_50_100_500.pbf \
  moi-2019/kinmen-pygm_10_50_100_500.pbf \
  aw3d30-3.1/matsu-pygm_10_50_100_500.pbf \
  aw3d30-3.1/n3islets-pygm_10_50_100_500.pbf \
  aw3d30-3.1/wuqiu-pygm_10_50_100_500.pbf \
  moi-2022/taiwan16_20m-marker-pygms.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2027
taiwan-lite-contour-mix-2027: ele_taiwan_20_100_500_mix-2027.pbf
ele_taiwan_20_100_500_mix-2027.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2026/taiwan16_60m_cubic-gdal_20_100_500.pbf \
  moi-2025/penghu_10m-gdal_20_100_500.pbf \
  moi-2026/kinmen_10m-gdal_20_100_500.pbf \
  aw3d30-4.1/matsu-gdal_20_100_500.pbf \
  aw3d30-4.1/n3islets-gdal_20_100_500.pbf \
  aw3d30-4.1/wuqiu-gdal_20_100_500.pbf \
  moi-2026/taiwan16_10m-marker-gdal.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2026
taiwan-lite-contour-mix-2026: ele_taiwan_20_100_500_mix-2026.pbf
ele_taiwan_20_100_500_mix-2026.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2026/taiwan16_60m-pygm_20_100_500.pbf \
  moi-2025/penghu-pygm_20_100_500.pbf \
  moi-2026/kinmen-pygm_20_100_500.pbf \
  aw3d30-4.1/matsu-pygm_20_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_20_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_20_100_500.pbf \
  moi-2026/taiwan16_20m-marker-pygms.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2025
taiwan-lite-contour-mix-2025: ele_taiwan_20_100_500_mix-2025.pbf
ele_taiwan_20_100_500_mix-2025.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2025/taiwan16_60m-pygm_20_100_500.pbf \
  moi-2025/penghu-pygm_20_100_500.pbf \
  moi-2025/kinmen-pygm_20_100_500.pbf \
  aw3d30-4.1/matsu-pygm_20_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_20_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_20_100_500.pbf \
  moi-2025/taiwan16_20m-marker-pygms.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2024
taiwan-lite-contour-mix-2024: ele_taiwan_20_100_500_mix-2024.pbf
ele_taiwan_20_100_500_mix-2024.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2024/taiwan16_60m-pygm_20_100_500.pbf \
  moi-2019/penghu-pygm_20_100_500.pbf \
  moi-2019/kinmen-pygm_20_100_500.pbf \
  aw3d30-4.1/matsu-pygm_20_100_500.pbf \
  aw3d30-4.1/n3islets-pygm_20_100_500.pbf \
  aw3d30-4.1/wuqiu-pygm_20_100_500.pbf \
  moi-2024/taiwan16_20m-marker-pygms.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2023
taiwan-lite-contour-mix-2023: ele_taiwan_20_100_500_mix-2023.pbf
ele_taiwan_20_100_500_mix-2023.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2022/taiwan16_60m-pygm_20_100_500.pbf \
  moi-2019/penghu-pygm_20_100_500.pbf \
  moi-2019/kinmen-pygm_20_100_500.pbf \
  aw3d30-3.1/matsu-pygm_20_100_500.pbf \
  aw3d30-3.1/n3islets-pygm_20_100_500.pbf \
  aw3d30-3.1/wuqiu-pygm_20_100_500.pbf \
  moi-2022/taiwan16_20m-marker-pygms.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


moi-2026/taiwan_20m.tif: moi-2026/.unzip
moi-2026/kinmen_20m.tif: moi-2026/.unzip
moi-2026/kinmen.tif: moi-2026/kinmen_20m.tif
	ln -sf kinmen_20m.tif $@
moi-2026/.unzip: moi-2026/2026dtm20m.7z.001
	cd moi-2026/ && \
		7za x 2026dtm20m.7z.001
	touch $@

moi-2025/taiwan_20m.tif: moi-2025/.unzip
moi-2025/penghu_20m.tif: moi-2025/.unzip
moi-2025/kinmen_20m.tif: moi-2025/.unzip
moi-2025/penghu.tif: moi-2025/penghu_20m.tif
	ln -sf penghu_20m.tif $@
moi-2025/kinmen.tif: moi-2025/kinmen_20m.tif
	ln -sf kinmen_20m.tif $@
moi-2025/.unzip: moi-2025/2025dtm20m.7z.001
	cd moi-2025/ && \
		7za x 2025dtm20m.7z.001
	touch $@

moi-2024/taiwan_20m.tif: moi-2024/.unzip
moi-2024/.unzip: moi-2024/2024dtm20m.7z.001
	cd moi-2024/ && \
		7za x 2024dtm20m.7z.001
	touch $@


moi-2022/taiwan_20m.tif: moi-2022/.unzip
moi-2022/.unzip: moi-2022/2022dtm20m.7z.001
	cd moi-2022/ && \
		7za x 2022dtm20m.7z.001
	touch $@


.PHONY: taiwan-contour-2022
taiwan-contour-2022: ele_taiwan_10_100_500-2022.pbf
ele_taiwan_10_100_500-2022.pbf: \
  moi-2020/taiwan16_20m-gdal_10_100_500.pbf \
  moi-2019/penghu-gdal_10_100_500.pbf \
  moi-2019/kinmen-gdal_10_100_500.pbf \
  aw3d30-3.1/matsu-gdal_10_100_500.pbf \
  aw3d30-3.1/n3islets-gdal_10_100_500.pbf \
  aw3d30-3.1/wuqiu-gdal_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2022
taiwan-contour-mix-2022: ele_taiwan_10_100_500_mix-2022.pbf
ele_taiwan_10_100_500_mix-2022.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2020/taiwan16_20m-gdal_10_50_100_500.pbf \
  moi-2019/penghu-gdal_10_50_100_500.pbf \
  moi-2019/kinmen-gdal_10_50_100_500.pbf \
  aw3d30-3.1/matsu-gdal_10_50_100_500.pbf \
  aw3d30-3.1/n3islets-gdal_10_50_100_500.pbf \
  aw3d30-3.1/wuqiu-gdal_10_50_100_500.pbf \
  moi-2020/taiwan16-marker-gdal.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2022
taiwan-lite-contour-mix-2022: ele_taiwan_20_100_500_mix-2022.pbf
ele_taiwan_20_100_500_mix-2022.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2020/taiwan16_40m-gdal_20_100_500.pbf \
  moi-2019/penghu-gdal_20_100_500.pbf \
  moi-2019/kinmen-gdal_20_100_500.pbf \
  aw3d30-3.1/matsu-gdal_20_100_500.pbf \
  aw3d30-2.1/n3islets-gdal_20_100_500.pbf \
  aw3d30-2.1/wuqiu-gdal_20_100_500.pbf \
  moi-2020/taiwan16-marker-gdal.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2021
taiwan-contour-2021: ele_taiwan_10_100_500-2021.pbf
ele_taiwan_10_100_500-2021.pbf: \
  moi-2020/taiwan-pygm_10_100_500.pbf \
  moi-2019/penghu-pygm_10_100_500.pbf \
  moi-2019/kinmen-pygm_10_100_500.pbf \
  aw3d30-3.1/islands_nokinmen-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2021
taiwan-contour-mix-2021: ele_taiwan_10_100_500_mix-2021.pbf
ele_taiwan_10_100_500_mix-2021.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2020/taiwan-pygm_10_50_100_500.pbf \
  moi-2019/penghu-pygm_10_50_100_500.pbf \
  moi-2019/kinmen-pygm_10_50_100_500.pbf \
  aw3d30-3.1/islands_nokinmen-pygm_10_50_100_500.pbf \
  moi-2020/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2021
taiwan-lite-contour-mix-2021: ele_taiwan_20_100_500_mix-2021.pbf
ele_taiwan_20_100_500_mix-2021.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2020/taiwan-pygm_20_100_500.pbf \
  moi-2019/penghu-pygm_20_100_500.pbf \
  moi-2019/kinmen-pygm_20_100_500.pbf \
  aw3d30-3.1/islands_nokinmen-pygm_20_100_500.pbf \
  moi-2020/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2020
taiwan-contour-2020: ele_taiwan_10_100_500-2020.pbf
ele_taiwan_10_100_500-2020.pbf: \
  moi-2020/taiwan-pygm_10_100_500.pbf \
  moi-2019/penghu-pygm_10_100_500.pbf \
  moi-2019/kinmen-pygm_10_100_500.pbf \
  aw3d30-2.1/islands_nokinmen-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2020
taiwan-contour-mix-2020: ele_taiwan_10_100_500_mix-2020.pbf
ele_taiwan_10_100_500_mix-2020.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2020/taiwan-pygm_10_50_100_500.pbf \
  moi-2019/penghu-pygm_10_50_100_500.pbf \
  moi-2019/kinmen-pygm_10_50_100_500.pbf \
  aw3d30-2.1/islands_nokinmen-pygm_10_50_100_500.pbf \
  moi-2020/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2020
taiwan-lite-contour-mix-2020: ele_taiwan_20_100_500_mix-2020.pbf
ele_taiwan_20_100_500_mix-2020.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2020/taiwan-pygm_20_100_500.pbf \
  moi-2019/penghu-pygm_20_100_500.pbf \
  moi-2019/kinmen-pygm_20_100_500.pbf \
  aw3d30-2.1/islands_nokinmen-pygm_20_100_500.pbf \
  moi-2020/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2019
taiwan-contour-2019: ele_taiwan_10_100_500-2019.pbf
ele_taiwan_10_100_500-2019.pbf: \
  moi-2019/taiwan-pygm_10_100_500.pbf \
  moi-2019/penghu-pygm_10_100_500.pbf \
  moi-2019/kinmen-pygm_10_100_500.pbf \
  aw3d30-2.1/islands_nokinmen-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2019
taiwan-contour-mix-2019: ele_taiwan_10_100_500_mix-2019.pbf
ele_taiwan_10_100_500_mix-2019.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2019/taiwan-pygm_10_50_100_500.pbf \
  moi-2019/penghu-pygm_10_50_100_500.pbf \
  moi-2019/kinmen-pygm_10_50_100_500.pbf \
  aw3d30-2.1/islands_nokinmen-pygm_10_50_100_500.pbf \
  moi-2019/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2019
taiwan-lite-contour-mix-2019: ele_taiwan_20_100_500_mix-2019.pbf
ele_taiwan_20_100_500_mix-2019.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2019/taiwan-pygm_20_100_500.pbf \
  moi-2019/penghu-pygm_20_100_500.pbf \
  moi-2019/kinmen-pygm_20_100_500.pbf \
  aw3d30-2.1/islands_nokinmen-pygm_20_100_500.pbf \
  moi-2019/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2018
taiwan-contour-2018: ele_taiwan_10_100_500-2018.pbf
ele_taiwan_10_100_500-2018.pbf: \
  moi-2018/taiwan-pygm_10_100_500.pbf \
  moi-2016/penghu-pygm_10_100_500.pbf \
  aw3d30-2.1/islands-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2018
taiwan-contour-mix-2018: ele_taiwan_10_100_500_mix-2018.pbf
ele_taiwan_10_100_500_mix-2018.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2018/taiwan-pygm_10_50_100_500.pbf \
  moi-2016/penghu-pygm_10_50_100_500.pbf \
  aw3d30-2.1/islands-pygm_10_50_100_500.pbf \
  moi-2018/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2018
taiwan-lite-contour-mix-2018: ele_taiwan_20_100_500_mix-2018.pbf
ele_taiwan_20_100_500_mix-2018.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2018/taiwan-pygm_20_100_500.pbf \
  moi-2016/penghu-pygm_20_100_500.pbf \
  aw3d30-2.1/islands-pygm_20_100_500.pbf \
  moi-2018/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-2016
taiwan-contour-2016: ele_taiwan_10_100_500-2016.pbf
ele_taiwan_10_100_500-2016.pbf: \
  moi-2016/taiwan-pygm_10_100_500.pbf \
  moi-2016/penghu-pygm_10_100_500.pbf \
  aw3d30-2.1/islands-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-contour-mix-2016
taiwan-contour-mix-2016: ele_taiwan_10_50_100_500_mix-2016.pbf
ele_taiwan_10_50_100_500_mix-2016.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2016/taiwan-pygm_10_50_100_500.pbf \
  moi-2016/penghu-pygm_10_50_100_500.pbf \
  aw3d30-2.1/islands-pygm_10_50_100_500.pbf \
  moi-2016/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


.PHONY: taiwan-lite-contour-mix-2016
taiwan-lite-contour-mix-2016: ele_taiwan_20_100_500_mix-2016.pbf
ele_taiwan_20_100_500_mix-2016.pbf: \
  $(LAND_POLYGONS_DIR)/taiwan-sealand.pbf \
  moi-2016/taiwan-pygm_20_100_500.pbf \
  moi-2016/penghu-pygm_20_100_500.pbf \
  aw3d30-2.1/islands-pygm_20_100_500.pbf \
  moi-2016/marker-pygm.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		7000000000 \
		4000000000 \
		$^


## 
## Inputs 
##

moi-2020/taiwan_20m.tif: moi-2020/.unzip
moi-2020/.unzip: moi-2020/2020dtm20m.7z.001
	cd moi-2020/ && \
		7za x 2020dtm20m.7z.001 && \
		mv 2020dtm20m.tif taiwan_20m.tif
	touch $@


moi-2019/taiwan_20m.tif: moi-2019/.unzip
moi-2019/penghu.tif: moi-2019/.unzip
moi-2019/kinmen.tif: moi-2019/.unzip
moi-2019/.unzip: moi-2019/DEMg_20m.7z.001
	cd moi-2019/ && \
		7za x DEMg_20m.7z.001 && \
		mv DEMg_geoid2014_20m_20190515.tif taiwan_20m.tif && \
		mv DEMg_20m_PH_20190521.tif penghu.tif && \
		mv DEMg_20m_KM_20190521.tif kinmen.tif
	touch $@


moi-2018/taiwan_20m.tif: moi-2018/.unzip
moi-2018/.unzip:
	cd moi-2018/ && \
		7za x DEM_20m.7z.001 && \
		mv DEM_20m.tif taiwan_20m.tif
	touch $@


moi-2016/taiwan_20m.tif: moi-2016/.unzip
moi-2016/penghu.tif: moi-2016/.unzip
moi-2016/.unzip: moi-2016/dem_20m.7z.001
	cd moi-2016/ && \
		7za x dem_20m.7z.001 && \
		mv dem_20m.tif taiwan_20m.tif && \
		mv phDEM_20m_119.tif penghu.tif
	touch $@


# Extract individual .tif from .tif.7z on demand
%.tif: %.tif.7z
	cd $(dir $@) && \
	7za x $(notdir $<)
	touch $@

# Generic pattern for other aw3d30 directories (for backward compatibility)
aw3d30-%/.unzip:
	cd aw3d30-$* && \
	7za x aw3d30-$*.7z
	touch $@


##
## zero tif ==gdal_contour==> contour shp
## 

%-ogr.pbf: %-ogr.osm
	osmium renumber -s 0,0,0 $^ -Oo $@


%-ogr.osm: %.shp
	time ogr2osm \
		--no-memory-copy \
		--force \
		$^ \
		-o $@


%-ogr_10_100_500.pbf: %-c10-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_ext' \
		-m 100 \
		-M 500 \
		$^ \
		$@


%-ogr_20_100_500.pbf: %-c20-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_ext' \
		-m 100 \
		-M 500 \
		$^ \
		$@


%-ogr_100_500_1000.pbf: %-c100-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_ext' \
		-m 500 \
		-M 1000 \
		$^ \
		$@


%-ogr_40t_100_500_1000.pbf: %-c100-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_40m' \
		-m 500 \
		-M 1000 \
		$^ \
		$@


%-ogr_80t_100_500_1000.pbf: %-c100-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_80m' \
		-m 500 \
		-M 1000 \
		$^ \
		$@


%-ogr_160t_100_500_1000.pbf: %-c100-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_160m' \
		-m 500 \
		-M 1000 \
		$^ \
		$@


%-ogr_320t_100_500_1000.pbf: %-c100-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_320m' \
		-m 500 \
		-M 1000 \
		$^ \
		$@


%-ogr_640t_100_500_1000.pbf: %-c100-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_640m' \
		-m 500 \
		-M 1000 \
		$^ \
		$@


%-ogr_1280t_100_500_1000.pbf: %-c100-ogr.pbf
	python3 tools/gdal2pyhgtmap.py \
		-t 'contour_1280m' \
		-m 500 \
		-M 1000 \
		$^ \
		$@

##############################################################################
# MOI DTM -> WGS84 10m (cubic) -> gdal_contour, used by the 2027 contours
#
# The TWD97 20m cells are merged and clamped on their own grid, then resampled
# to WGS84 once only. The chain used until 2026 (bilinear to WGS84 20m, bilinear
# again to 15m) lowers summits by about 4m on average.
##############################################################################
# Sources share the same 20m TWD97 grid, so "near" copies the cells unchanged.
NATIVE_WARP = gdalwarp -s_srs EPSG:3826 -r near
moi-2026/taiwan16_20m-native.tif: moi-2026/taiwan_20m.tif moi-2016/taiwan_20m.tif moi-2020/taiwan_20m.tif tools/fill_void.py
	rm -f $@
	$(NATIVE_WARP) -t_srs EPSG:3826 -ot Float32 -co BIGTIFF=YES -dstnodata -32767 $< $@
	# Leshan: only the cells that 2026 lacks, shifted to meet the 2026 data around them
	python3 tools/fill_void.py -c moi-2026/void_area.shp moi-2016/taiwan_20m.tif $@
	$(NATIVE_WARP) -cutline moi-2026/guishan_ludao.shp moi-2020/taiwan_20m.tif $@

# Sea and negative elevations become 0
MOI_NATIVE0 := moi-2026/taiwan16_20m-native0.tif moi-2026/kinmen-native0.tif moi-2025/penghu-native0.tif
moi-2026/taiwan16_20m-native0.tif: moi-2026/taiwan16_20m-native.tif
moi-2026/kinmen-native0.tif: moi-2026/kinmen_20m.tif
moi-2025/penghu-native0.tif: moi-2025/penghu_20m.tif
$(MOI_NATIVE0):
	rm -f $@
	gdal_calc.py \
		--NoDataValue=0 \
		--type=Float32 \
		--co=BIGTIFF=YES \
		--calc="(A > 0) * A" \
		-A $< \
		--outfile=$@

MOI_10M_ZERO := moi-2026/taiwan16_10m-zero.tif moi-2026/kinmen_10m-zero.tif moi-2025/penghu_10m-zero.tif
moi-2026/taiwan16_10m-zero.tif: moi-2026/taiwan16_20m-native0.tif
moi-2026/kinmen_10m-zero.tif: moi-2026/kinmen-native0.tif
moi-2025/penghu_10m-zero.tif: moi-2025/penghu-native0.tif
# Coarser, for the lite contours
moi-2026/taiwan16_60m_cubic-zero.tif: moi-2026/taiwan16_20m-native0.tif
moi-2026/taiwan16_60m_cubic-zero.tif: WARP_RES = 0.000552327360420
$(MOI_10M_ZERO): WARP_RES = 0.000092054560070
# -et 0: exact coordinates. The default approximation puts the contours about 1m south.
$(MOI_10M_ZERO) moi-2026/taiwan16_60m_cubic-zero.tif:
	rm -f $@
	gdalwarp \
		-et 0 \
		-t_srs EPSG:4326 \
		-tr $(WARP_RES) $(WARP_RES) \
		-r cubic \
		-srcnodata None \
		-ot Float32 \
		-multi -wo NUM_THREADS=8 -wm 1024 \
		-co COMPRESS=LZW -co PREDICTOR=3 -co BIGTIFF=YES \
		$< \
		$@

# GeoPackage, because a shapefile is limited to 2GB
%-c10.gpkg: %-zero.tif
	rm -f $@
	gdal_contour \
		-i 10 \
		-a height \
		-f GPKG \
		$< \
		$@

# AW3D30 is already a WGS84 grid, so it is contoured as is: resampling it to a
# finer grid adds no detail, and bilinear would lower the summits.
CONTOUR_2027 := \
  moi-2026/taiwan16_10m moi-2026/kinmen_10m moi-2025/penghu_10m \
  aw3d30-4.1/matsu aw3d30-4.1/n3islets aw3d30-4.1/wuqiu
# Mapsforge writes an elevation only on a segment long enough to hold the text, so
# this also sets how dense the labels are: 0.000014 (about 1.5m) keeps them just
# under the density of the 15m pyhgtmap contours; 0.00001 is visibly sparser.
CONTOUR_EPSILON = 0.000014
aw3d30-4.1/%-gdal_10_100_500.pbf: CONTOUR_EPSILON = 0.00003
$(CONTOUR_2027:%=%-gdal_10_100_500.pbf): %-gdal_10_100_500.pbf: %-c10.gpkg
	python3 tools/contour2pbf.py \
		-e $(CONTOUR_EPSILON) \
		-t 'contour_ext' \
		-m 100 \
		-M 500 \
		$< \
		$@

# Lite: every 20m
LITE_2027 := \
  moi-2026/taiwan16_60m_cubic moi-2026/kinmen_10m moi-2025/penghu_10m \
  aw3d30-4.1/matsu aw3d30-4.1/n3islets aw3d30-4.1/wuqiu
$(LITE_2027:%=%-gdal_20_100_500.pbf): %-gdal_20_100_500.pbf: %-c10.gpkg
	python3 tools/contour2pbf.py \
		-e 0.00005 \
		-i 20 \
		-t 'contour_ext' \
		-m 100 \
		-M 500 \
		$< \
		$@

# Label lines: Mapsforge draws only the elevation text along them. They are the
# contours themselves, simplified more for each zoom (9px at the most), so
# that the text stays on the contour. The coarse grids used before put it aside.
# A larger tolerance makes longer segments, and so denser labels.
MARKERS_2027 := 80m 160m 320m 640m 1280m
MARKER_PBFS_2027 := $(MARKERS_2027:%=moi-2026/taiwan16_10m-marker_%.pbf)
moi-2026/taiwan16_10m-marker_80m.pbf:   MARKER_EPSILON = 0.00005
moi-2026/taiwan16_10m-marker_160m.pbf:  MARKER_EPSILON = 0.000084
moi-2026/taiwan16_10m-marker_320m.pbf:  MARKER_EPSILON = 0.0004
moi-2026/taiwan16_10m-marker_640m.pbf:  MARKER_EPSILON = 0.0014
moi-2026/taiwan16_10m-marker_1280m.pbf: MARKER_EPSILON = 0.0016
moi-2026/taiwan16_10m-m100.gpkg: moi-2026/taiwan16_10m-c10.gpkg
	rm -f $@
	ogr2ogr -f GPKG -where 'CAST(height AS INTEGER) % 100 = 0' $@ $<

$(MARKER_PBFS_2027): moi-2026/taiwan16_10m-marker_%.pbf: moi-2026/taiwan16_10m-m100.gpkg
	python3 tools/contour2pbf.py \
		-e $(MARKER_EPSILON) \
		-i 100 \
		--drop-collapsed \
		-t 'contour_$*' \
		-m 500 \
		-M 1000 \
		$< \
		$@

moi-2026/taiwan16_10m-marker-gdal.pbf: $(MARKER_PBFS_2027)
	./tools/combine.sh $@ 1 1 $^


%-gdal_10_100_500.pbf: %-c10.shp
	python3 tools/contour-osm.py \
		-t 'contour_ext' \
		-m 100 \
		-M 500 \
		--datasource $^ \
		$@


%-gdal_20_100_500.pbf: %-c20.shp
	python3 tools/contour-osm.py \
		-t 'contour_ext' \
		-m 100 \
		-M 500 \
		--datasource $^ \
		$@


%-gdal_100_500_1000.pbf: %-c100.shp
	python3 tools/contour-osm.py \
		-t 'contour_ext' \
		-m 500 \
		-M 1000 \
		--datasource $^ \
		$@


%-c10.shp: %-zero.tif
	gdal_contour \
		-i 10 \
		-a height \
		$^ \
		$@


%-c20.shp: %-zero.tif
	gdal_contour \
		-i 20 \
		-a height \
		$^ \
		$@


%-c100.shp: %-zero.tif
	gdal_contour \
		-i 100 \
		-a height \
		$^ \
		$@


%-gdal_40t_100_500_1000.pbf: %-c100.shp
	python3 tools/contour-osm.py \
		-t 'contour_40m' \
		-m 500 \
		-M 1000 \
		--datasource $^ \
		$@


%-gdal_80t_100_500_1000.pbf: %-c100.shp
	python3 tools/contour-osm.py \
		-t 'contour_80m' \
		-m 500 \
		-M 1000 \
		--datasource $^ \
		$@


%-gdal_160t_100_500_1000.pbf: %-c100.shp
	python3 tools/contour-osm.py \
		-t 'contour_160m' \
		-m 500 \
		-M 1000 \
		--datasource $^ \
		$@


%-gdal_320t_100_500_1000.pbf: %-c100.shp
	python3 tools/contour-osm.py \
		-t 'contour_320m' \
		-m 500 \
		-M 1000 \
		--datasource $^ \
		$@


%-gdal_640t_100_500_1000.pbf: %-c100.shp
	python3 tools/contour-osm.py \
		-t 'contour_640m' \
		-m 500 \
		-M 1000 \
		--datasource $^ \
		$@


%-gdal_1280t_100_500_1000.pbf: %-c100.shp
	python3 tools/contour-osm.py \
		-t 'contour_1280m' \
		-m 500 \
		-M 1000 \
		--datasource $^ \
		$@


##
## zero tif ==pyhgtmap==> contour pbf
## 

%/taiwan16_15m-pygm_10_100_500.pbf: %/taiwan16_15m-zero.tif
	pyhgtmap \
		--step=10 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00001 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


%/taiwan16_20m-pygm_10_100_500.pbf: %/taiwan16_20m-zero.tif
	pyhgtmap \
		--step=10 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00001 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


%/taiwan16_40m-pygm_20_100_500.pbf: %/taiwan16_40m-zero.tif
	pyhgtmap \
		--step=20 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


moi-2016/taiwan-pygm_10_100_500.pbf: moi-2016/taiwan_20m-zero.tif
	pyhgtmap \
		--step=10 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00001 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


moi-2016/taiwan-pygm_20_100_500.pbf: moi-2016/taiwan_20m-zero.tif
	pyhgtmap \
		--step=20 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


%/penghu-pygm_10_100_500.pbf: %/penghu-zero.tif
	pyhgtmap \
		--step=10 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00001 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


%/penghu-pygm_20_100_500.pbf: %/penghu-zero.tif
	pyhgtmap \
		--step=20 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


moi-%/kinmen-pygm_10_100_500.pbf: moi-%/kinmen-zero.tif
	pyhgtmap \
		--step=10 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00001 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


moi-%/kinmen-pygm_20_100_500.pbf: moi-%/kinmen-zero.tif
	pyhgtmap \
		--step=20 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


%-pygm_10_100_500.pbf: %-zero.tif
	pyhgtmap \
		--step=10 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00003 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


%-pygm_20_100_500.pbf: %-zero.tif
	pyhgtmap \
		--step=20 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=500,100 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		--pbf \
		$^
	mv $(basename $(notdir $@))* $@


%_40m-pygm_40t_100_500_1000.pbf: %_40m-zero.tif
	pyhgtmap \
		--step=100 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=1000,500 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		$^
	mv $(basename $(notdir $@))* $(@:.pbf=.osm)
	$(SED_CMD) -e 's/contour_ext/contour_40m/g' -i $(@:.pbf=.osm)
	osmconvert \
		--out-pbf \
		$(@:.pbf=.osm) \
		-o=$@


%_80m-pygm_80t_100_500_1000.pbf: %_80m-zero.tif
	pyhgtmap \
		--step=100 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=1000,500 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		$^
	mv $(basename $(notdir $@))* $(@:.pbf=.osm)
	$(SED_CMD) -e 's/contour_ext/contour_80m/g' -i $(@:.pbf=.osm)
	osmconvert \
		--out-pbf \
		$(@:.pbf=.osm) \
		-o=$@


%_160m-pygm_160t_100_500_1000.pbf: %_160m-zero.tif
	pyhgtmap \
		--step=100 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=1000,500 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		$^
	mv $(basename $(notdir $@))* $(@:.pbf=.osm)
	$(SED_CMD) -e 's/contour_ext/contour_160m/g' -i $(@:.pbf=.osm)
	osmconvert \
		--out-pbf \
		$(@:.pbf=.osm) \
		-o=$@


%_320m-pygm_320t_100_500_1000.pbf: %_320m-zero.tif
	pyhgtmap \
		--step=100 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=1000,500 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		$^
	mv $(basename $(notdir $@))* $(@:.pbf=.osm)
	$(SED_CMD) -e 's/contour_ext/contour_320m/g' -i $(@:.pbf=.osm)
	osmconvert \
		--out-pbf \
		$(@:.pbf=.osm) \
		-o=$@


%_640m-pygm_640t_100_500_1000.pbf: %_640m-zero.tif
	pyhgtmap \
		--step=100 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=1000,500 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		$^
	mv $(basename $(notdir $@))* $(@:.pbf=.osm)
	$(SED_CMD) -e 's/contour_ext/contour_640m/g' -i $(@:.pbf=.osm)
	osmconvert \
		--out-pbf \
		$(@:.pbf=.osm) \
		-o=$@

%_1280m-pygm_1280t_100_500_1000.pbf: %_1280m-zero.tif
	pyhgtmap \
		--step=100 \
		--output-prefix=$(basename $(notdir $@)) \
		--line-cat=1000,500 \
		--simplifyContoursEpsilon=0.00005 \
		$(PHYGHT_OPTIONS) \
		$^
	mv $(basename $(notdir $@))* $(@:.pbf=.osm)
	$(SED_CMD) -e 's/contour_ext/contour_1280m/g' -i $(@:.pbf=.osm)
	osmconvert \
		--out-pbf \
		$(@:.pbf=.osm) \
		-o=$@

%/guishan_ludao-wgs84.tif: moi-2020/taiwan_20m-wgs84.tif
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-crop_to_cutline \
		-cutline $(dir $@)/guishan_ludao.shp \
		$^ \
		$@


%/three-wgs84.tif: moi-2020/taiwan_20m-wgs84.tif
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-crop_to_cutline \
		-cutline $(dir $@)/three_islands.shp \
		$^ \
		$@


%/fours-wgs84.tif: moi-2020/taiwan_20m-wgs84.tif
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-crop_to_cutline \
		-cutline $(dir $@)/four_islands.shp \
		$^ \
		$@


%/from2016-wgs84.tif: moi-2016/taiwan_20m-wgs84.tif
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-crop_to_cutline \
		-cutline $(dir $@)/void_area.shp \
		$^ \
		$@


%_10_50_100_500.pbf: %_10_100_500.pbf
	rm -f $@
	python3 tools/elevation_sub.py $< $@


%-marker-ogrs.pbf: \
	%_40m-ogr_40t_100_500_1000.pbf \
	%_80m-ogr_80t_100_500_1000.pbf \
	%_160m-ogr_160t_100_500_1000.pbf \
	%_320m-ogr_320t_100_500_1000.pbf \
	%_640m-ogr_640t_100_500_1000.pbf \
	%_1280m-ogr_1280t_100_500_1000.pbf 
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


%-marker-gdals.pbf: \
	%_40m-gdal_40t_100_500_1000.pbf \
	%_80m-gdal_80t_100_500_1000.pbf \
	%_160m-gdal_160t_100_500_1000.pbf \
	%_320m-gdal_320t_100_500_1000.pbf \
	%_640m-gdal_640t_100_500_1000.pbf \
	%_1280m-gdal_1280t_100_500_1000.pbf 
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


%-marker-pygms.pbf: \
	%_40m-pygm_40t_100_500_1000.pbf \
	%_80m-pygm_80t_100_500_1000.pbf \
	%_160m-pygm_160t_100_500_1000.pbf \
	%_320m-pygm_320t_100_500_1000.pbf \
	%_640m-pygm_640t_100_500_1000.pbf \
	%_1280m-pygm_1280t_100_500_1000.pbf 
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


# meter to degree in Taiwan area
#   10m: -tr 0.000092054560070 0.000092054560070
#   15m: -tr 0.000138081840105 0.000138081840105
#   20m: -tr 0.000184109120140 0.000184109120140 (20.4m roughly)
#   40m: -tr 0.000368218240280 0.000368218240280
#   60m: -tr 0.000552327360420 0.000552327360420
#   80m: -tr 0.000736436480560 0.000736436480560
#  160m: -tr 0.001472872961120 0.001472872961120
#  320m: -tr 0.002945745922240 0.002945745922240
#  640m: -tr 0.005891491844480 0.005891491844480
# 1280m: -tr 0.011782983688960 0.011782983688960

# taiwan16 has no native "bare" zero.tif of its own -- the source DTM is always
# named taiwan16_20m. The %_15m-zero.tif / %_60m-zero.tif resolution-variant
# rules below resample from a bare %-zero.tif, so alias it to the 20m original.
moi-%/taiwan16-zero.tif: moi-%/taiwan16_20m-zero.tif
	ln -sf taiwan16_20m-zero.tif $@

# Resolution variant pattern rules (work for all base files: taiwan16_20m, kumano_kodo, annapurna, etc.)
%_10m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.000092054560070 0.000092054560070 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%_15m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.000138081840105 0.000138081840105 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%_40m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.000368218240280 0.000368218240280 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%_60m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.000552327360420 0.000552327360420 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%_80m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.000736436480560 0.000736436480560 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%_160m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.001472872961120 0.001472872961120 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%_320m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.002945745922240 0.002945745922240 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%_640m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.005891491844480 0.005891491844480 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%_1280m-zero.tif: %-zero.tif
	rm -f $@
	gdalwarp \
		 $(OUTPUTS) \
		-dstnodata $(NODATA_VALUE) \
		-tr 0.011782983688960 0.011782983688960 \
		-r bilinear \
		-wt $(WORKING_TYPE) \
		$^ \
		$@


%-zero.tif: %-nodata0.tif
	rm -f $@
	gdal_translate \
		$(OUTPUTS) \
		-a_nodata none \
		$^ \
		$@


# moi-2022/taiwan16_20m-nodata0.tif: moi-2022/taiwan16_20m-nodata.tif
# 	rm -f $@
# 	gdal_calc.py \
# 		--NoDataValue=0 \
# 		--calc="0" \
# 		-A $^ \
# 		--outfile=$@

%-nodata0.tif: %-nodata.tif
	rm -f $@
	gdal_calc.py \
		--NoDataValue=0 \
		--calc="(A > 0) * A" \
		-A $^ \
		--outfile=$@


moi-2026/taiwan16_20m-nodata.tif: moi-2026/taiwan_20m-wgs84.tif moi-2026/from2016-wgs84.tif moi-2026/guishan_ludao-wgs84.tif
moi-2025/taiwan16_20m-nodata.tif: moi-2025/taiwan_20m-wgs84.tif moi-2025/from2016-wgs84.tif moi-2025/guishan_ludao-wgs84.tif
moi-2024/taiwan16_20m-nodata.tif: moi-2024/taiwan_20m-wgs84.tif moi-2024/from2016-wgs84.tif moi-2024/three-wgs84.tif
moi-2022/taiwan16_20m-nodata.tif: moi-2022/taiwan_20m-wgs84.tif moi-2022/from2016-wgs84.tif moi-2022/fours-wgs84.tif
%/taiwan16_20m-nodata.tif: %/taiwan_20m-wgs84.tif %/from2016-wgs84.tif
	rm -f $@
	gdal_merge.py \
		$(OUTPUTS) \
		-n $(NODATA_VALUE) -a_nodata $(NODATA_VALUE) \
		$^ \
		-o $@


%-nodata.tif: %-wgs84.tif
	rm -f $@
	gdal_merge.py \
		$(OUTPUTS) \
		-n $(NODATA_VALUE) -a_nodata $(NODATA_VALUE) \
		$^ \
		-o $@


%-wgs84.tif: %.tif
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		$(GDALWARP_WGS84_OPTIONS) \
		$^ \
		$@


aw3d30-%/n3islets-nodata0.tif: aw3d30-%/ALPSMLC30_N025E122_DSM.tif
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-crop_to_cutline \
		-cutline aw3d30-$*/n3islets.shp \
		-dstnodata 0 \
		aw3d30-$*/ALPSMLC30_N025E122_DSM.tif \
		$@


aw3d30-2.1/n3islets-nodata0.tif: aw3d30-2.1/.unzip
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-crop_to_cutline \
		-cutline aw3d30-2.1/n3islets.shp \
		-dstnodata 0 \
		aw3d30-2.1/N025E122_AVE_DSM.tif \
		$@


aw3d30-%/matsu-nodata0.tif: aw3d30-%/ALPSMLC30_N026E119_DSM.tif aw3d30-%/ALPSMLC30_N026E120_DSM.tif aw3d30-%/ALPSMLC30_N025E119_DSM.tif
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-crop_to_cutline \
		-cutline aw3d30-$*/matsu.shp \
		-dstnodata 0 \
		aw3d30-$*/ALPSMLC30_N026E119_DSM.tif \
		aw3d30-$*/ALPSMLC30_N026E120_DSM.tif \
		aw3d30-$*/ALPSMLC30_N025E119_DSM.tif \
		$@


aw3d30-2.1/matsu-nodata0.tif: aw3d30-2.1/.unzip
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-crop_to_cutline \
		-cutline aw3d30-2.1/matsu.shp \
		-dstnodata 0 \
		aw3d30-2.1/N026E119_AVE_DSM.tif \
		aw3d30-2.1/N026E120_AVE_DSM.tif \
		aw3d30-2.1/N025E119_AVE_DSM.tif \
		$@


aw3d30-%/wuqiu-nodata0.tif: aw3d30-%/ALPSMLC30_N024E119_DSM.tif
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-crop_to_cutline \
		-cutline aw3d30-$*/wuqiu.shp \
		-dstnodata 0 \
		aw3d30-$*/ALPSMLC30_N024E119_DSM.tif \
		$@


aw3d30-2.1/wuqiu-nodata0.tif: aw3d30-2.1/.unzip
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-crop_to_cutline \
		-cutline aw3d30-2.1/wuqiu.shp \
		-dstnodata 0 \
		aw3d30-2.1/N024E119_AVE_DSM.tif \
		$@


aw3d30-2.1/kinmen-nodata0.tif: aw3d30-2.1/.unzip
	rm -f $@
	gdalwarp \
		$(OUTPUTS) \
		-crop_to_cutline \
		-cutline aw3d30-2.1/kinmen.shp \
		-dstnodata 0 \
		aw3d30-2.1/N024E118_AVE_DSM.tif \
		$@

aw3d30-2.1/islands-pygm_10_100_500.pbf: \
  aw3d30-2.1/kinmen-pygm_10_100_500.pbf \
  aw3d30-2.1/matsu-pygm_10_100_500.pbf \
  aw3d30-2.1/n3islets-pygm_10_100_500.pbf \
  aw3d30-2.1/wuqiu-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


aw3d30-2.1/islands-pygm_20_100_500.pbf: \
  aw3d30-2.1/kinmen-pygm_20_100_500.pbf \
  aw3d30-2.1/matsu-pygm_20_100_500.pbf \
  aw3d30-2.1/n3islets-pygm_20_100_500.pbf \
  aw3d30-2.1/wuqiu-pygm_20_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


%/islands_nokinmen-pygm_10_100_500.pbf: \
  %/matsu-pygm_10_100_500.pbf \
  %/n3islets-pygm_10_100_500.pbf \
  %/wuqiu-pygm_10_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


%/islands_nokinmen-pygm_20_100_500.pbf: \
  %/matsu-pygm_20_100_500.pbf \
  %/n3islets-pygm_20_100_500.pbf \
  %/wuqiu-pygm_20_100_500.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


moi-2016/marker-pygm.pbf: \
  moi-2016/taiwan-pygm_40m.pbf \
  moi-2016/taiwan-pygm_80m.pbf \
  moi-2016/taiwan-pygm_160m.pbf \
  moi-2016/taiwan-pygm_320m.pbf \
  moi-2016/taiwan-pygm_640m.pbf \
  moi-2016/taiwan-pygm_1280m.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


moi-2018/marker-pygm.pbf: \
  moi-2018/taiwan-pygm_40m.pbf \
  moi-2018/taiwan-pygm_80m.pbf \
  moi-2018/taiwan-pygm_160m.pbf \
  moi-2018/taiwan-pygm_320m.pbf \
  moi-2018/taiwan-pygm_640m.pbf \
  moi-2018/taiwan-pygm_1280m.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^


moi-2019/marker-pygm.pbf: \
  moi-2019/taiwan-pygm_40m.pbf \
  moi-2019/taiwan-pygm_80m.pbf \
  moi-2019/taiwan-pygm_160m.pbf \
  moi-2019/taiwan-pygm_320m.pbf \
  moi-2019/taiwan-pygm_640m.pbf \
  moi-2019/taiwan-pygm_1280m.pbf
	# combines all dependences
	./tools/combine.sh \
		$@ \
		1 \
		1 \
		$^

