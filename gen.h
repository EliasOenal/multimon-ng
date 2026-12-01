/*
 *      gen.h -- generate different test signals
 *
 *      Copyright (C) 1997
 *          Thomas Sailer (sailer@ife.ee.ethz.ch, hb9jnx@hb9w.che.eu)
 *
 *      This program is free software; you can redistribute it and/or modify
 *      it under the terms of the GNU General Public License as published by
 *      the Free Software Foundation; either version 2 of the License, or
 *      (at your option) any later version.
 *
 *      This program is distributed in the hope that it will be useful,
 *      but WITHOUT ANY WARRANTY; without even the implied warranty of
 *      MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 *      GNU General Public License for more details.
 *
 *      You should have received a copy of the GNU General Public License
 *      along with this program; if not, write to the Free Software
 *      Foundation, Inc., 675 Mass Ave, Cambridge, MA 02139, USA.
 */

/* ---------------------------------------------------------------------- */

#include <stdint.h>

#define SAMPLE_RATE 22050
#define MS(x) ((float)(x)*SAMPLE_RATE/1000)

/* Phase A only: reserve one of the 128 frame positions for delivery. */
#define FLEX_GEN_GROUP_MAX (127 * 43)
#define FLEX_GEN_SHORT_MAX 1933312u

extern const int costabi[0x400];

#define COS(x) costabi[(((x)>>6)&0x3ffu)]

enum gen_type { gentype_dtmf, gentype_sine, gentype_zvei, gentype_hdlc, gentype_uart, gentype_clipfsk, gentype_flex, gentype_pocsag, gentype_mpt1327 };

struct gen_params {
	enum gen_type type;
	int ampl;
	union {
		struct {
			int duration;
			int pause;
			char str[256];
		} dtmf;
		struct {
			int duration;
			int freq;
		} sine;
		struct {
			int duration;
			int pause;
			char str[256];
		} zvei;
		struct {
			int modulation;
			int txdelay;
			int pktlen;
			unsigned char pkt[256];
		} uart;
		struct {
			int modulation;
			int txdelay;
			int pktlen;
			unsigned char pkt[256];
		} clipfsk;
		struct {
			int modulation;
			int txdelay;
			int pktlen;
			unsigned char pkt[256];
		} hdlc;
		struct {
			uint32_t capcode;
			int cycle;
			int frame;
			int errors;
			char message[256];
			/* Group call: heap-allocated group_count member capcodes. */
			uint32_t *group_capcodes;
			int group_count;
		} flex;
		struct {
			uint32_t address;
			int function;      /* 0=numeric, 1-3=alphanumeric */
			int baud;          /* 512, 1200, or 2400 */
			int errors;        /* Number of bit errors to inject (0-3) */
			int invert;        /* Invert output polarity */
			char message[4096]; /* as long a message as the decoder holds */
		} pocsag;
		struct {
			uint64_t info[32]; /* information bits 1-48 of each codeword */
			int count;
			unsigned int sys;  /* system identity code for the CCSCs */
			int errors;        /* bit errors to inject in every codeword (0-2) */
		} mpt1327;
	} p;
};

struct gen_state {
	union {
		struct {
			int ch_idx;
			int ph_row, ph_col, phinc_row, phinc_col;
			int time, time2;
		} dtmf;
		struct {
			int ph, phinc;
			int time;
		} sine;
		struct {
			int ch_idx;
			int ph, phinc;
			int time, time2;
		} zvei;
		struct {
			int ch_idx, bitmask;
			unsigned int ph, phinc, bitph;
			unsigned int datalen;
			unsigned char data[512];
		} uart;
		struct {
			int ch_idx, bitmask;
			unsigned int ph, phinc, bitph;
			unsigned int datalen;
			unsigned char data[512];
		} clipfsk;
		struct {
			int lastb;
			int ch_idx, bitmask;
			unsigned int ph, phinc, bitph;
			unsigned int datalen;
			unsigned char data[512];
		} hdlc;
		struct {
			int bit_idx;
			unsigned int bitph;
			unsigned int datalen;
			unsigned char *data;   /* heap-allocated; size = datalen bytes */
		} flex;
		struct {
			int bit_idx;
			float bitph;
			int baud;
			unsigned int datalen;
			unsigned char data[8192]; /* preamble and the batches of a 4096-character message */
		} pocsag;
		struct {
			unsigned int ph, phinc, bitph;
			unsigned int bit_idx, nbits;
			unsigned char data[1024];
		} mpt1327;
	} s;
};

extern void gen_init_dtmf(struct gen_params *p, struct gen_state *s);
extern int gen_dtmf(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

extern void gen_init_sine(struct gen_params *p, struct gen_state *s);
extern int gen_sine(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

extern void gen_init_zvei(struct gen_params *p, struct gen_state *s);
extern int gen_zvei(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

extern void gen_init_uart(struct gen_params *p, struct gen_state *s);
extern int gen_uart(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

extern void gen_init_clipfsk(struct gen_params *p, struct gen_state *s);
extern int gen_clipfsk(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

extern void gen_init_hdlc(struct gen_params *p, struct gen_state *s);
extern int gen_hdlc(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

extern void gen_init_flex(struct gen_params *p, struct gen_state *s);
extern int gen_flex(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

extern void gen_init_pocsag(struct gen_params *p, struct gen_state *s);
extern int gen_pocsag(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

extern int gen_mpt1327_valid_sys(unsigned int sys);
extern void gen_init_mpt1327(struct gen_params *p, struct gen_state *s);
extern int gen_mpt1327(signed short *buf, int buflen, struct gen_params *p, struct gen_state *s);

/* Scope text generator - uses callback-based API */
typedef void (*gen_write_t)(void *ctx, const short *samples, int count);
extern void gen_init_scope(void);
extern int gen_scope(const char *text, int txtlen, gen_write_t write_cb, void *ctx);
