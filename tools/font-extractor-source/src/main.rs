use std::{env, fs::{self, File, OpenOptions}, io::{Read, Seek, SeekFrom, Write}, path::Path, process};
use sha2::{Digest, Sha256};

const PAK_SIZE: u64 = 232_280_053;
const PAK_SHA: &str = "4cb2f76fbc89e2b4133a24cc7112fcf26aec5648fe0caf02814cd8fa513721a5";
struct Font { name: &'static str, offset: u64, size: usize, blocks: &'static [(u64,u64)], sha: &'static str }
const FONTS: &[Font] = &[
 Font { name: "AveriaSerifLibre-Regular.ufont", offset: 37771264, size: 108868, blocks: &[(89,37692),(37692,45005)], sha: "f8a6d9dce1b9aeae2dad5d5fc4c3a71d7340b339d693c0f73e265d030731e957" },
 Font { name: "AveriaSerifLibre-Bold.ufont", offset: 37672960, size: 112832, blocks: &[(89,37804),(37804,45782)], sha: "1d9687cdee060ec416cf0367e12063781ba77485fad32b698124f1bade2839f3" },
 Font { name: "AveriaSerifLibre-BoldItalic.ufont", offset: 37720064, size: 137060, blocks: &[(105,37383),(37383,48509),(48509,50414)], sha: "36123413646a9478393e0939265a461fdb4565f96f7e823010f48b57ab4fab55" },
 Font { name: "Glory.ufont", offset: 38506496, size: 361616, blocks: &[(153,29598),(29598,61629),(61629,76027),(76027,86870),(86870,98056),(98056,102744)], sha: "b640ea2f29cf28adcff68878dc3ee74c55e9fa548ae037c4ffe432494d9d7f61" }
];
fn sha_file(f: &mut File) -> Result<String,String> {
 f.seek(SeekFrom::Start(0)).map_err(|_| "Cannot read source package")?;
 let mut h=Sha256::new(); let mut b=[0u8;65536];
 loop { let n=f.read(&mut b).map_err(|_| "Cannot hash source package")?; if n==0 {break} h.update(&b[..n]); }
 Ok(format!("{:x}",h.finalize()))
}
fn extract(source: &Path, dest: &Path) -> Result<(),String> {
 let mut input=File::open(source).map_err(|_| "Cannot open source package")?;
 if input.metadata().map_err(|_| "Cannot inspect source package")?.len()!=PAK_SIZE || sha_file(&mut input)?!=PAK_SHA { return Err("Unsupported game package. No output was written.".into()) }
 let output=dest.join("VOIN/Content/Interface/Fonts");
 for font in FONTS { if output.join(font.name).exists() { return Err("Output font already exists; refusing to overwrite.".into()) } }
 let mut decoded=Vec::new();
 for font in FONTS {
  let mut raw=vec![0u8;font.size];
  for (i,&(start,end)) in font.blocks.iter().enumerate() {
   input.seek(SeekFrom::Start(font.offset+start)).map_err(|_| "Cannot seek source block")?;
   let mut packed=vec![0u8;(end-start) as usize]; input.read_exact(&mut packed).map_err(|_| "Cannot read source block")?;
   let begin=i*65536; let finish=usize::min(begin+65536,font.size);
   let consumed=lztans::decode(&packed,&mut raw[begin..finish]).map_err(|e| format!("Font block decode failed: {e:?}"))?;
   if consumed!=packed.len() { return Err("Unexpected compressed block length".into()) }
  }
  if format!("{:x}",Sha256::digest(&raw))!=font.sha { return Err("Extracted font verification failed. No output was written.".into()) }
  decoded.push(raw);
 }
 fs::create_dir_all(&output).map_err(|_| "Cannot create output folder")?;
 for (font,raw) in FONTS.iter().zip(decoded) {
  let mut file=OpenOptions::new().write(true).create_new(true).open(output.join(font.name)).map_err(|_| "Cannot create output font")?;
  file.write_all(&raw).map_err(|_| "Cannot write output font")?;
  println!("Verified {}",font.name);
 }
 Ok(())
}
fn main() {
 let args:Vec<_>=env::args_os().collect();
 if args.len()!=3 { eprintln!("Usage: ExtractFonts.exe <VOIN-Windows.pak> <output-folder>"); process::exit(2); }
 if let Err(e)=extract(Path::new(&args[1]),Path::new(&args[2])) { eprintln!("{e}"); process::exit(1); }
}
