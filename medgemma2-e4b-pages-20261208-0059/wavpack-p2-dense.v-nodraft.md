```markdown
## 2.0 Block Header

Here is the 32-byte little-endian header at the front of every WavPack block:

```c
typedef struct {
    char ckID [4];          // "// "wvpk"
    uint32_t ckSize;        // // size of entire block (minus 8)
    uint16_t t_version;     // // 0x402 to 0x410 are valid for decode
    uchar block_index_u8;   // // upper 8 bits of 40-bit block_index
    uchar total_samples_u8; // // upper 8 bits of 40-bit total_samples
    uint32_t t_total_samples; // // lower 32 bits of total samples for
    // entire file, but this is only valid
    // if block_index == 0 and a value of -1
    // indicates an unknown length
    uint32_t block_index;    // // lower 32 bit index of the first sample
    // in the block relative to file start,
    // normally this is zero in first block
    uint32_t block_samples;  // // number of samples in this block, 0 =
    // non-audio block
    uint32_t t_flags;       // // various flags for id and decoding
    uint32_t t_crc;         // // crc for actual decoded data
} WavPackHeader;
```

Note that in this context the meaning of "samples" refers to a complete sample for all channels
(sometimes called a "frame"). Therefore, in a stereo or multichannel file the actual number of numeric
samples is this value multiplied by the number of channels. For version 5.0, this was extended from 32
bits to 40 bits with the upper 8 bits placed in previously unused bytes in the header. Note that the 40-bit
t_total_samples reserves values with the lower 32 bits all set to represent an unknown length, so
loading and storing this is a little tricky (see src/wavpack_local.h for macros to do this).

Normally, the first block of a WavPack file that contains audio data (blocks may contain only metadata,
especially at the beginning and end of a file) would have block_index == 0 and t_total_samples
would be equal to the total number of samples in the file. However, there are exceptions to this rule.
For example, a file may be created such that its total length is unknown (i.e. with pipes) and in this case
the lower 32 bits of t_total_samples are 1. For these files, the WavPack decoder will attempt to seek
to the end of the file to determine the actual length, and if this fails then the length is simply unknown.

Another case is where a WavPack file is created by cutting a portion out of a longer WavPack file (or
from a WavPack stream). Since this file would start with a block that didn't have block_index == 0,
the length would be unknown until a seek to end was performed.

It is also possible to have streamed WavPack data. In this case both the block_index and
t_total_samples fields are ignored for every block and the decoder simply decodes every block
encountered indefinitely.

Note that the first block that contains audio samples in a WavPack file determines the format of the
entire file (i.e., the format may not change arbitrarily). This refers to sample bit depth and format (i.e.,
integer/float), sample rate, and channel count and layout. However, other characteristics that are
transparent to the library client may change (e.g., lossless vs hybrid, bitrate, and speed modes).
```