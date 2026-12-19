# Crystal 1.0's sources

The commits Crystal 1.0 (crystal-1.0-ipados18.7_spaced) was built from, as MANIFEST lists them, and where each one is
public. Every public repository carries the tag `crystal-1.0-ipados18.7_spaced` on the commit below; the manifest
`crystal-1.0-ipados18.7_spaced.xml` in open-mapple/manifest pins the same commits.

| project | built from | public |
| --- | --- | --- |
| build/mapple | a56872d5781f9dba65e259fd1ebdfaceabeea20c | open-mapple/mapple_build at a56872d5781f9dba65e259fd1ebdfaceabeea20c |
| vendor/mapple | 1a88f03a3ca9a4244a87261b6820de639b892f7c | open-mapple/mapple_vendor at 1a88f03a3ca9a4244a87261b6820de639b892f7c |
| device/realme/spaced | 13d6e9cce3836b0ea34c28eee38c64d92fd2902d | open-mapple/xnu_device_realme_spaced at 13d6e9cce3836b0ea34c28eee38c64d92fd2902d |
| mapple/loader | 6aafe4179883e87d487175086f3541d36d32e8d0 | open-mapple/mapple_loader at 6aafe4179883e87d487175086f3541d36d32e8d0 |
| mapple/userland | 7e0b77f2e795e17dee28e6e7674d7e94713e15da | open-mapple/mapple_userland at 7e0b77f2e795e17dee28e6e7674d7e94713e15da |
| mapple/gpu/mali | 107d418a6714757830b90aff29d0faa9687189d4 | open-mapple/mapple_gpu_mali at 107d418a6714757830b90aff29d0faa9687189d4 |
| kernel/mapple | c310c17497193731b85af78f85cf95a0b238c2d8 | open-mapple/xnu_kernel_mapple at c310c17497193731b85af78f85cf95a0b238c2d8 |
| kernel/mediatek/common | 367d3a68cf23ab34e1b39a970d6e5d087dcebb6b | open-mapple/xnu_kernel_mediatek-common at 74405621e96a5d9177e72c484b3310d32fa1a61c |
| kernel/mediatek/mt6781 | f37a29a7beb72c7b4e7a5299ba4410f891e52c14 | open-mapple/xnu_kernel_mediatek_mt6781 at d8ab83ddc666d475deb9e623f27929b46e2f92bf |
| mapple/manager | f654815d5f919c0718588c859a41173a67ab0279 | closed (Mapple) |
| mapple/telephony | 37b572e682f929c7fd5ea1c56ba22966d5670a02 | closed (telephony) |
| hardware/mediatek/telephony | 3bddc88f0597c8eeb76386380ad4ed6e42dea062 | closed (telephony) |
| mapple/assembler | 9cb605e29079c2d2d296fcee20e4895044543b5a | closed (mapple-assemble) |
| mapple_install | 868ccd27f4d38f248df6bc00b8f1acb63f47df84 | closed (mapple-install) |
| mapple/splitboot | aac4fdd936538675ed0d5ca091aef4da6f830580 | open-mapple/mapple_splitboot at aac4fdd936538675ed0d5ca091aef4da6f830580 |

The two MediaTek kernel repositories are public copies of the released commits without the modem drivers, which are
published later with their paper. Their public sources therefore do not rebuild the identical kernel. Every other public
project is at the released commit. Mapple, mapple-assemble, mapple-install and the telephony code are closed.
