#!/bin/bash
# Test suite for multimon-ng
#
# Usage: ./test/run_tests.sh
#
# Environment variables:
#   MULTIMON   - Path to multimon-ng binary (default: ./build/multimon-ng)
#   GEN_NG     - Path to gen-ng binary (default: ./build/gen-ng)
#   WINE_CMD   - Wine command for Windows binaries (e.g., "wine64")

set -e

# Resolve directories
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEST_DIR="$SCRIPT_DIR"
SAMPLES_DIR="$SCRIPT_DIR/samples"
BCH_REF_DIR="$SAMPLES_DIR/bch_reference"

# Source helper functions
source "$SCRIPT_DIR/lib/helpers.sh"

# Binary paths (can be overridden)
MULTIMON=${MULTIMON:-./build/multimon-ng}
GEN_NG=${GEN_NG:-./build/gen-ng}
WINE_CMD=${WINE_CMD:-}

# Export for helper functions
export MULTIMON GEN_NG WINE_CMD TEST_DIR

# Check binary exists
check_binary() {
    if [ -z "$WINE_CMD" ]; then
        [ -x "$1" ] || { echo "Error: $1 not found. Build first or set path."; exit 1; }
    else
        [ -f "$1" ] || { echo "Error: $1 not found."; exit 1; }
    fi
}

check_binary "$MULTIMON"

echo "Running multimon-ng tests..."
echo "Binary: $MULTIMON"
[ -n "$WINE_CMD" ] && echo "Wine: $WINE_CMD"
echo

FAILED=0

# =============================================================================
# Basic decoder tests (sample files)
# =============================================================================
echo "Basic decoder tests:"

run_test "UFSK1200" "UFSK1200" "auto" "$SAMPLES_DIR/ufsk1200.raw" \
    "N3000000000005000102000000F7" \
    "N3000400001405000106000400D7" \
    "N3001200002000000100001200BA" \
    || FAILED=1

run_test "X10" "X10" "auto" "$SAMPLES_DIR/x10rf.wav" \
    "bstring = 00110000110011110001000011101111" \
    "housecode = P 2" \
    || FAILED=1

run_test "POCSAG512" "POCSAG512" "flac" "$SAMPLES_DIR/POCSAG_sample_-_512_bps.flac" \
    "POCSAG512: Address:  273040  Function: 3  Alpha:   512 B SIDE ZZZZZZ" \
    || FAILED=1

run_test "POCSAG1200" "POCSAG1200" "auto" "$SAMPLES_DIR/POCSAG_sample_-_1200_bps.flac" \
    "POCSAG1200: Address:  273040  Function: 3  Alpha:   +++TIME=0008300324" \
    || FAILED=1

run_test "POCSAG2400" "POCSAG2400" "flac" "$SAMPLES_DIR/POCSAG_sample_-_2400_bps.flac" \
    "POCSAG2400: Address: 1022869  Function: 1  Alpha:   +++TIME=0008300324" \
    || FAILED=1

# FLEX_NEXT sample: real-world 1600/2FSK P2000 proef-alarm (Netherlands)
# Tests: 1600/2FSK decode, fragment reassembly (F→C continuation),
#        instruction messages (INS), group/tagged messages (TG),
#        K checksum, signature validation
run_test "FLEX_NEXT 1600/2FSK P2000 proef-alarm" "FLEX_NEXT" "flac" "$SAMPLES_DIR/FLEX_1600_2fsk_P2000_proef_alarm.flac" \
    "1600/2|14.116.A|0001120103|S|ALN|K.0/3.N0.R0.K+.SIG+|test" \
    "1600/2|00.012.A|0001180000|S|ALN|K.0/3.N0.R0.K+.SIG+|TESTOPROEP MOB" \
    "1600/2|00.012.A|0001400521|S|ALN|K.0/3.N0.R0.K+.SIG+|Test: Proefalarm Ochtend Brandweer Veiligheidsregio Rotterdam Rijnmond." \
    "1600/2|00.013.A|0001400141|S|ALN|C.1/0.N0.R0.K+.SIG+|Test: Proefalarm Ochtend Brandweer Veiligheidsregio Rotterdam Rijnmond." \
    "1600/2|00.039.A|0001420033|S|INS|K.GRP|slot=4 deliver_frame=40" \
    "1600/2|00.040.A|0002029572 0001420033 0001420999|T|ALN|K.0/3.N0.R0.K+.SIG+.G4|A2 (DIA: ja) AMBU 17133" \
    "1600/2|00.038.A|0001123201|S|ALN|K.0/3.N0.R0.K+.SIG+|B2 Eindhoven Rit: 105012" \
    || FAILED=1


# =============================================================================
# BCH reference tests (pre-generated files for regression testing)
# =============================================================================
if [ -d "$BCH_REF_DIR" ]; then
    echo
    echo "BCH reference tests:"
    
    # FLEX BCH (mix of auto and explicit)
    run_test "FLEX BCH clean" "FLEX" "auto" "$BCH_REF_DIR/flex_clean.raw" \
        "000123456" "FLEX_REF_CLEAN" || FAILED=1
    run_test "FLEX BCH 1-bit" "FLEX" "raw" "$BCH_REF_DIR/flex_1bit.raw" \
        "000234567" "FLEX_REF_1BIT" || FAILED=1
    run_test "FLEX BCH 2-bit" "FLEX" "auto" "$BCH_REF_DIR/flex_2bit.raw" \
        "000345678" "FLEX_REF_2BIT" || FAILED=1
    
    # POCSAG BCH (mix of auto and explicit)
    run_test "POCSAG BCH clean" "POCSAG1200" "raw" "$BCH_REF_DIR/pocsag_clean.raw" \
        "Address:  111111" "POCSAG_REF_CLEAN" || FAILED=1
    run_test "POCSAG BCH 1-bit" "POCSAG1200" "auto" "$BCH_REF_DIR/pocsag_1bit.raw" \
        "Address:  222222" "POCSAG_REF_1BIT" || FAILED=1
    run_test "POCSAG BCH 2-bit" "POCSAG1200" "raw" "$BCH_REF_DIR/pocsag_2bit.raw" \
        "Address:  333333" "POCSAG_REF_2BIT" || FAILED=1
    
    # POCSAG inverted polarity BCH (mix of auto and explicit)
    run_test "POCSAG inv BCH clean" "POCSAG1200" "auto" "$BCH_REF_DIR/pocsag_inv_clean.raw" \
        "Address:  444444" "POCSAG_INV_CLEAN" || FAILED=1
    run_test "POCSAG inv BCH 1-bit" "POCSAG1200" "raw" "$BCH_REF_DIR/pocsag_inv_1bit.raw" \
        "Address:  555555" "POCSAG_INV_1BIT" || FAILED=1
    run_test "POCSAG inv BCH 2-bit" "POCSAG1200" "auto" "$BCH_REF_DIR/pocsag_inv_2bit.raw" \
        "Address:  666666" "POCSAG_INV_2BIT" || FAILED=1
fi

# =============================================================================
# GSC decoder tests
# =============================================================================
echo
echo "GSC decoder tests:"

run_test "GSC tone" "GSC" "flac" "$SAMPLES_DIR/gsc_capture.flac" \
    "GSC: Address: 5050059  Function: 1  Tone" \
    || FAILED=1

run_test "GSC numeric short" "GSC" "flac" "$SAMPLES_DIR/gsc_capture.flac" \
    "GSC: Address: 2345675  Function: 1  Numeric: \"555-1234\"" \
    || FAILED=1

run_test "GSC numeric max" "GSC" "flac" "$SAMPLES_DIR/gsc_capture.flac" \
    "GSC: Address: 3456785  Function: 1  Numeric: \"123456789012345678901234\"" \
    || FAILED=1

run_test "GSC alpha short" "GSC" "flac" "$SAMPLES_DIR/gsc_capture.flac" \
    "GSC: Address: 3333335  Function: 1  Alpha:   \"CALL 555-1234\"" \
    || FAILED=1

run_test "GSC alpha long" "GSC" "flac" "$SAMPLES_DIR/gsc_capture.flac" \
    "ABCDEFGHIJKLMNOPQRSTUVWXYZ" \
    "THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG" \
    || FAILED=1

run_test "GSC voice" "GSC" "flac" "$SAMPLES_DIR/gsc_capture.flac" \
    "GSC: Address: 1234561  Function: 1  Voice: message start" \
    "GSC: Address: 1234561  Function: 1  Voice: message end" \
    || FAILED=1

run_test "GSC preamble indices" "GSC" "flac" "$SAMPLES_DIR/gsc_capture.flac" \
    "PREAMBLE0" \
    "PREAMBLE1" \
    "PREAMBLE5" \
    "PREAMBLE9" \
    || FAILED=1

# GSC IQ capture tests (real-world Swiss financial paging, batch mode)
run_test "GSC IQ batch mode" "GSC" "flac" "$SAMPLES_DIR/gsc_iq_capture.flac" \
    "GSC: Address: 0011015  Function: 1  Alpha:" \
    "CHF 1.5347/52" \
    || FAILED=1

run_test "GSC IQ batch second addr" "GSC" "flac" "$SAMPLES_DIR/gsc_iq_capture.flac" \
    "GSC: Address: 0010015  Function: 1  Alpha:" \
    "CHF1.5347/52 DEM1.6699/06" \
    || FAILED=1

run_test "GSC IQ normal preamble" "GSC" "flac" "$SAMPLES_DIR/gsc_iq_capture.flac" \
    "GSC: Address: 0021015  Function: 1  Alpha:" \
    "SWF 1.5345-55" \
    "STG 1.4317-22" \
    || FAILED=1

run_test "GSC IQ stock indices" "GSC" "flac" "$SAMPLES_DIR/gsc_iq_capture.flac" \
    "GSC: Address: 0021017  Function: 3  Alpha:" \
    "SPI 1323" \
    "DAX 171" \
    || FAILED=1

run_test "GSC IQ commodities" "GSC" "flac" "$SAMPLES_DIR/gsc_iq_capture.flac" \
    "GSC: Address: 0011017  Function: 3  Alpha:" \
    "XAU 326.45/6.95" \
    "OIL 189" \
    || FAILED=1

run_test "GSC IQ SMI index" "GSC" "flac" "$SAMPLES_DIR/gsc_iq_capture.flac" \
    "GSC: Address: 0021016  Function: 2  Alpha:" \
    "SMI 2166.6" \
    "PLTUZ 347.50-900" \
    || FAILED=1

run_test "GSC IQ message count" "GSC" "flac" "$SAMPLES_DIR/gsc_iq_capture.flac" \
    "GSC: Address: 0011015" \
    "GSC: Address: 0010015" \
    "GSC: Address: 0021015" \
    "GSC: Address: 0021017" \
    "GSC: Address: 0021016" \
    "GSC: Address: 0011017" \
    || FAILED=1

# =============================================================================
# End-to-end tests (gen-ng -> multimon-ng)
# =============================================================================
if [ -z "$WINE_CMD" ]; then
    [ -x "$GEN_NG" ] && GEN_NG_AVAILABLE=1 || GEN_NG_AVAILABLE=0
else
    [ -f "$GEN_NG" ] && GEN_NG_AVAILABLE=1 || GEN_NG_AVAILABLE=0
fi

if [ $GEN_NG_AVAILABLE -eq 1 ]; then
    echo
    echo "DTMF/ZVEI end-to-end tests:"
    
    run_gen_decode_test "DTMF digits" \
        '-d "123456"' "DTMF" "DTMF: 1" "DTMF: 2" "DTMF: 3" "DTMF: 4" "DTMF: 5" "DTMF: 6" || FAILED=1
    
    run_gen_decode_test "DTMF with letters" \
        '-d "0ABCD"' "DTMF" "DTMF: 0" "DTMF: A" "DTMF: B" "DTMF: C" "DTMF: D" || FAILED=1
    
    run_gen_decode_test "DTMF star pound" \
        '-d "*#"' "DTMF" "DTMF: *" "DTMF: #" || FAILED=1
    
    run_gen_decode_test "ZVEI1 sequence" \
        '-z "12345"' "ZVEI1" "ZVEI1: 12345" || FAILED=1
    
    run_gen_decode_test "ZVEI1 with E" \
        '-z "1E234"' "ZVEI1" "ZVEI1: 1E234" || FAILED=1
    
    echo
    echo "FLEX end-to-end tests:"
    
    run_gen_decode_test "FLEX short message" \
        '-f "Hi" -F 12345' "FLEX" "000012345" "ALN" "Hi" || FAILED=1
    
    run_gen_decode_test "FLEX medium message" \
        '-f "Test 123 ABC" -F 99999' "FLEX" "000099999" "Test 123 ABC" || FAILED=1
    
    run_gen_decode_test "FLEX special chars" \
        '-f "Hello World! @2024" -F 500000' "FLEX" "000500000" "Hello World! @2024" || FAILED=1
    
    run_gen_decode_test "FLEX min capcode" \
        '-f "MinCap" -F 1' "FLEX" "000000001" "MinCap" || FAILED=1
    
    run_gen_decode_test "FLEX 1-bit error" \
        '-f "Error1" -F 54321 -e 1' "FLEX" "000054321" "Error1" || FAILED=1
    
    run_gen_decode_test "FLEX 2-bit error" \
        '-f "Error2" -F 11111 -e 2' "FLEX" "000011111" "Error2" || FAILED=1
    
    run_gen_decode_expect_fail "FLEX 3-bit error (uncorrectable)" \
        '-f "Error3" -F 22222 -e 3' "FLEX" || FAILED=1
    
    run_gen_decode_test "FLEX_NEXT decoder (gen-ng)" \
        '-f "FLEX_NEXT test" -F 777777' "FLEX_NEXT" "0000777777" "FLEX_NEXT test" || FAILED=1

    # Check the delivery's complete member field and JSON array. Enrollment
    # output alone must not satisfy these group regressions.
    TESTS_RUN=$((TESTS_RUN + 1))
    if python3 "$SCRIPT_DIR/test_flex_groups.py"; then
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        FAILED=1
    fi
    
    echo
    echo "POCSAG end-to-end tests:"
    
    run_gen_decode_test "POCSAG1200 alpha" \
        '-P "Hello" -A 12345 -B 1200' "POCSAG1200" "Address:   12345" "Hello" || FAILED=1
    
    run_gen_decode_test "POCSAG1200 alpha long" \
        '-P "Hello World! This is a test." -A 54321 -B 1200' "POCSAG1200" "Address:   54321" "Function: 3" "Alpha:" "Hello World!" || FAILED=1
    
    run_gen_decode_test "POCSAG1200 numeric" \
        '-P "1234567890" -A 67890 -B 1200 -N' "POCSAG1200" "Address:   67890" "Function: 0" "Numeric:" "1234567890" || FAILED=1
    
    run_gen_decode_test "POCSAG1200 numeric special" \
        '-P "123-456.789" -A 22222 -B 1200 -N' "POCSAG1200" "Address:   22222" "123-456.789" || FAILED=1
    
    run_gen_decode_test "POCSAG512 alpha" \
        '-P "Test 512" -A 11111 -B 512' "POCSAG512" "Address:   11111" "Test 512" || FAILED=1
    
    run_gen_decode_test "POCSAG2400 alpha" \
        '-P "Test 2400" -A 99999 -B 2400' "POCSAG2400" "Address:   99999" "Test 2400" || FAILED=1
    
    run_gen_decode_test "POCSAG1200 large address" \
        '-P "BigAddr" -A 2097151 -B 1200' "POCSAG1200" "Address: 2097151" "BigAddr" || FAILED=1
    
    run_gen_decode_test "POCSAG1200 min address" \
        '-P "MinAddr" -A 8 -B 1200' "POCSAG1200" "Address:       8" "MinAddr" || FAILED=1

    # Messages past the old 512-byte buffer (about 585 characters), as e-mail
    # and alarm gateways send them: every character, the end included.
    LONG_MSG="$(printf 'Long message line %04d. ' $(seq 1 160))LONGEND"
    for baud in 512 1200 2400; do
        run_gen_decode_test "POCSAG$baud alpha 3847 characters" \
            "-P \"$LONG_MSG\" -A 76543 -B $baud" "POCSAG$baud" "Address:   76543" "Long message line 0001." "Long message line 0160. LONGEND" || FAILED=1
    done
    
    echo
    echo "POCSAG BCH error correction tests:"
    
    run_gen_decode_test "POCSAG 1-bit error" \
        '-P "ErrTest1" -A 11111 -e 1' "POCSAG1200" "Address:   11111" "ErrTest1" || FAILED=1
    
    run_gen_decode_test "POCSAG 2-bit error" \
        '-P "ErrTest2" -A 22222 -e 2' "POCSAG1200" "Address:   22222" "ErrTest2" || FAILED=1
    
    run_gen_decode_expect_fail "POCSAG 3-bit error (uncorrectable)" \
        '-P "ErrTest3" -A 33333 -e 3' "POCSAG1200" || FAILED=1
    
    echo
    echo "POCSAG inverted polarity tests:"
    
    run_gen_decode_test "POCSAG inverted alpha" \
        '-P "InvertTest" -A 44444 -I' "POCSAG1200" "Address:   44444" "InvertTest" || FAILED=1
    
    run_gen_decode_test "POCSAG inverted numeric" \
        '-P "9876543210" -A 55555 -I -N' "POCSAG1200" "Address:   55555" "Numeric:" "9876543210" || FAILED=1
    
    run_gen_decode_test "POCSAG inverted 1-bit error" \
        '-P "InvErr1" -A 66666 -I -e 1' "POCSAG1200" "Address:   66666" "InvErr1" || FAILED=1
    
    run_gen_decode_test "POCSAG inverted 2-bit error" \
        '-P "InvErr2" -A 77777 -I -e 2' "POCSAG1200" "Address:   77777" "InvErr2" || FAILED=1
    
    echo
    echo "POCSAG polarity option tests:"
    
    # Normal signal with -P auto (default): should decode
    run_gen_decode_test_with_opts "POCSAG normal with -P auto" \
        '-P "NormAuto" -A 11111' "POCSAG1200" "-P auto" "Address:   11111" "NormAuto" || FAILED=1
    
    # Normal signal with -P normal: should decode
    run_gen_decode_test_with_opts "POCSAG normal with -P normal" \
        '-P "NormNorm" -A 22222' "POCSAG1200" "-P normal" "Address:   22222" "NormNorm" || FAILED=1
    
    # Normal signal with -P inverted: should NOT decode
    run_gen_decode_no_output_test "POCSAG normal with -P inverted (expect fail)" \
        '-P "NormInv" -A 33333' "POCSAG1200" "-P inverted" || FAILED=1
    
    # Inverted signal with -P auto: should decode
    run_gen_decode_test_with_opts "POCSAG inverted with -P auto" \
        '-P "InvAuto" -A 44444 -I' "POCSAG1200" "-P auto" "Address:   44444" "InvAuto" || FAILED=1
    
    # Inverted signal with -P inverted: should decode
    run_gen_decode_test_with_opts "POCSAG inverted with -P inverted" \
        '-P "InvInv" -A 55555 -I' "POCSAG1200" "-P inverted" "Address:   55555" "InvInv" || FAILED=1
    
    # Inverted signal with -P normal: should NOT decode
    run_gen_decode_no_output_test "POCSAG inverted with -P normal (expect fail)" \
        '-P "InvNorm" -A 66666 -I' "POCSAG1200" "-P normal" || FAILED=1
    
    echo
    echo "MPT1327 end-to-end tests:"

    # Codewords as 48 information bits: ALH, GTC, ACK, AHYQ, BCAST, CAT 001 address
    # codeword with two data codewords, MOVE; made-up system and identities
    MPT1327_CODEWORDS="800004015800,8c0ac83d8a98,8c0acc2054c0,8c0acc5bffd1,96190c70cc00,8c0acc840000,0123456789ab,0fedcba98765,8c0acc6dc828"

    run_gen_decode_test "MPT1327 control channel" \
        "-m $MPT1327_CODEWORDS -M 0x1234" "MPT1327" \
        "MPT1327: ALH PFIX=0 IDENT1=DUMMYI CHAN4=5 WT=3 M=0 N=0" \
        "MPT1327: CCSC SYS=1234" \
        "MPT1327: GTC PFIX=12 IDENT1=345 D=0 CHAN=123 IDENT2=678 N=0" \
        "MPT1327: ACK PFIX=12 IDENT1=345 IDENT2=678 QUAL=0 N=0" \
        "MPT1327: AHYQ PFIX=12 IDENT1=345 IDENT2=TSCI STATUS=17" \
        "MPT1327: BCAST SYSDEF=5 SYS=4321 CHAN=204 ADJSITE=0" \
        "MPT1327: CAT=001 PFIX=12 IDENT1=345 PARAMS=0x040000" \
        "MPT1327: DATA 0x0123456789ab" \
        "MPT1327: DATA 0x0fedcba98765" \
        "MPT1327: MOVE PFIX=12 IDENT1=345 CONT=456 M=5" || FAILED=1

    # One data codeword: a filler data codeword keeps the slot structure (3.3.3.2)
    run_gen_decode_test "MPT1327 odd data codewords" \
        "-m 800004015800,0123456789ab,8c0acc2054c0 -M 0x1234" "MPT1327" \
        "MPT1327: DATA 0x0123456789ab" \
        "MPT1327: DATA 0x000000000000" \
        "MPT1327: ACK PFIX=12 IDENT1=345 IDENT2=678 QUAL=0 N=0" || FAILED=1

    run_gen_decode_test "MPT1327 1-bit errors" \
        "-m $MPT1327_CODEWORDS -M 0x1234 -e 1" "MPT1327" \
        "MPT1327: CCSC SYS=1234" \
        "MPT1327: GTC PFIX=12 IDENT1=345 D=0 CHAN=123 IDENT2=678 N=0" \
        "MPT1327: DATA 0x0fedcba98765" \
        "MPT1327: MOVE PFIX=12 IDENT1=345 CONT=456 M=5" || FAILED=1

    run_gen_decode_expect_fail "MPT1327 2-bit errors (uncorrectable)" \
        "-m $MPT1327_CODEWORDS -M 0x1234 -e 2" "MPT1327" || FAILED=1

    run_gen_decode_test_with_opts "MPT1327 JSON" \
        "-m $MPT1327_CODEWORDS -M 0x1234" "MPT1327" "--json" \
        '{"demod_name":"MPT1327","message":"CCSC","sys":"1234"}' \
        '{"demod_name":"MPT1327","message":"GTC","pfix":12,"ident1":345,"d":0,"chan":123,"ident2":678,"n":0}' \
        '{"demod_name":"MPT1327","message":"AHYQ","pfix":12,"ident1":345,"ident2":8190,"status":17}' \
        '{"demod_name":"MPT1327","message":"UNDECODED","cat":"001","pfix":12,"ident1":345,"params":"0x040000"}' \
        '{"demod_name":"MPT1327","message":"DATA","info":"0x0fedcba98765"}' || FAILED=1

    # Reject malformed options with the documented parse-error status and
    # diagnostic. A crash or failed Wine launch must not count as success.
    expect_mpt_gen_rejection() {
        local expected="$1"
        local output status
        shift
        if output=$(run_gen_ng -t raw "$@" "$TEST_DIR/tmp_$$.raw" 2>&1); then
            status=0
        else
            status=$?
        fi
        if [ "$status" -ne 2 ] || [[ "$output" != *"$expected"* ]]; then
            echo "  Expected exit 2 and '$expected'; got exit $status:"
            printf '    %s\n' "$output"
            return 1
        fi
        return 0
    }

    # SYS=5422 produces an embedded SYNC in the CCSC information field.
    TESTS_RUN=$((TESTS_RUN + 1))
    echo -n "Testing MPT1327 prohibited system identity... "
    if expect_mpt_gen_rejection 'gen: -M system identity creates an embedded SYNC' \
        -m 800004015800 -M 5422; then
        echo -e "${GREEN}PASSED${NC} (rejected as expected)"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}FAILED${NC}"
        FAILED=1
    fi
    rm -f "$TEST_DIR/tmp_$$.raw"

    TESTS_RUN=$((TESTS_RUN + 1))
    echo -n "Testing MPT1327 malformed generator options... "
    if expect_mpt_gen_rejection 'gen: -m requires up to' -m '800004015800,' &&
       expect_mpt_gen_rejection 'gen: -m requires at least one' -m '' &&
       expect_mpt_gen_rejection 'gen: -e must be 0-2' -m 800004015800 -e junk; then
        echo -e "${GREEN}PASSED${NC} (rejected as expected)"
        TESTS_PASSED=$((TESTS_PASSED + 1))
    else
        echo -e "${RED}FAILED${NC}"
        FAILED=1
    fi
    rm -f "$TEST_DIR/tmp_$$.raw"

    echo "WAV roundtrip tests (sox integration):"
    
    run_gen_decode_wav_test "POCSAG wav roundtrip" \
        '-P "WavTest" -A 88888' "POCSAG1200" "Address:   88888" "WavTest" || FAILED=1
    
    run_gen_decode_wav_test "FLEX wav roundtrip" \
        '-f "FlexWav" -F 1234567' "FLEX" "1234567" "FlexWav" || FAILED=1
else
    echo
    echo "Skipping end-to-end tests (gen-ng not available)"
fi

# =============================================================================
# Summary
# =============================================================================
echo
echo "Tests: $TESTS_PASSED/$TESTS_RUN passed"

[ $FAILED -ne 0 ] && exit 1
exit 0
