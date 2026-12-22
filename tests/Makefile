
ASM=map 8296screen virtpet i2c i2ckbd i2ckbd2 dacdma dacfile dacirq spriteirq sprite2irq
BASIC=readflash rtcc batmem sdcard showcols eeprom dacfload  sprite sprite2

all: ${ASM} ${BASIC} upeteth

clean:
	rm -f ${ASM} ${BASIC}
	rm -f upeteth upeteth.o65

${ASM}: %: %.a65
	xa -w -XMASM $< -o $@

${BASIC}: %: %.lst
	petcat -w40 -o $@ $<

upeteth: upeteth.s enceth.inc         
	xa -R -XCA65 -o $@.o65 $<     
	reloc65 -X -o $@ $@.o65       

