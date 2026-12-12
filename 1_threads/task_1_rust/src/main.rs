use std::env;
use std::fs;
use std::path::Path;
use std::thread;
use std::time::Instant;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct Pixel {
    r: u8,
    g: u8,
    b: u8,
}

#[derive(Clone, Debug, PartialEq, Eq)]
struct Image {
    width: usize,
    height: usize,
    pixels: Vec<Pixel>,
}

#[derive(Clone, Copy)]
struct Block {
    x: usize,
    y: usize,
    width: usize,
    height: usize,
    color: Pixel,
}

fn read_ppm(path: &Path) -> Result<Image, String> {
    let text = fs::read_to_string(path).map_err(|e| format!("Не удалось прочитать файл: {e}"))?;
    let mut words = text
        .lines()
        .flat_map(|line| line.split('#').next().unwrap_or("").split_whitespace());

    if words.next() != Some("P3") {
        return Err("Поддерживается только текстовый формат PPM P3".into());
    }
    let mut next_number = |name: &str| -> Result<usize, String> {
        words
            .next()
            .ok_or_else(|| format!("Отсутствует параметр: {name}"))?
            .parse::<usize>()
            .map_err(|_| format!("Некорректное число: {name}"))
    };

    let width = next_number("ширина")?;
    let height = next_number("высота")?;
    let max_color = next_number("максимальное значение цвета")?;
    if width == 0 || height == 0 || max_color != 255 {
        return Err("Нужны ненулевые размеры и максимальное значение цвета 255".into());
    }
    let expected = width
        .checked_mul(height)
        .and_then(|n| n.checked_mul(3))
        .ok_or("Слишком большие размеры изображения")?;
    let components: Vec<u8> = words
        .map(|word| {
            word.parse::<u8>()
                .map_err(|_| format!("Компонент RGB вне диапазона 0..255: {word}"))
        })
        .collect::<Result<_, _>>()?;
    if components.len() != expected {
        return Err(format!("Ожидалось {expected} компонентов RGB, получено {}", components.len()));
    }
    let pixels = components
        .chunks_exact(3)
        .map(|c| Pixel { r: c[0], g: c[1], b: c[2] })
        .collect();
    Ok(Image { width, height, pixels })
}

fn write_ppm(path: &Path, image: &Image) -> Result<(), String> {
    if let Some(parent) = path.parent() {
        fs::create_dir_all(parent).map_err(|e| format!("Нельзя создать папку: {e}"))?;
    }
    let mut text = format!("P3\n{} {}\n255\n", image.width, image.height);
    for row in image.pixels.chunks(image.width) {
        for pixel in row {
            text.push_str(&format!("{} {} {}  ", pixel.r, pixel.g, pixel.b));
        }
        text.push('\n');
    }
    fs::write(path, text).map_err(|e| format!("Не удалось сохранить файл: {e}"))
}

fn block_count(image: &Image, size: usize) -> (usize, usize) {
    (image.width.div_ceil(size), image.height.div_ceil(size))
}

fn calculate_block(image: &Image, size: usize, index: usize) -> Block {
    let (columns, _) = block_count(image, size);
    let x = (index % columns) * size;
    let y = (index / columns) * size;
    let width = size.min(image.width - x);
    let height = size.min(image.height - y);
    let (mut red, mut green, mut blue) = (0u64, 0u64, 0u64);

    for row in y..(y + height) {
        for col in x..(x + width) {
            let pixel = image.pixels[row * image.width + col];
            red += u64::from(pixel.r);
            green += u64::from(pixel.g);
            blue += u64::from(pixel.b);
        }
    }
    let count = (width * height) as u64;
    let color = Pixel {
        r: (red / count) as u8,
        g: (green / count) as u8,
        b: (blue / count) as u8,
    };
    Block { x, y, width, height, color }
}

fn sequential_blocks(image: &Image, size: usize) -> Vec<Block> {
    let (columns, rows) = block_count(image, size);
    (0..columns * rows)
        .map(|index| calculate_block(image, size, index))
        .collect()
}

fn parallel_blocks(image: &Image, size: usize, threads: usize) -> Vec<Block> {
    let (columns, rows) = block_count(image, size);
    let total = columns * rows;
    let workers = threads.min(total);

    thread::scope(|scope| {
        let mut handles = Vec::new();
        for worker in 0..workers {
            handles.push(scope.spawn(move || {
                let mut own_blocks = Vec::new();
                for index in (worker..total).step_by(workers) {
                    own_blocks.push(calculate_block(image, size, index));
                }
                own_blocks
            }));
        }
        handles
            .into_iter()
            .flat_map(|handle| handle.join().expect("Ошибка выполнения потока"))
            .collect()
    })
}

fn apply_blocks(image: &Image, blocks: &[Block]) -> Image {
    let mut result = image.clone();
    for block in blocks {
        for row in block.y..(block.y + block.height) {
            for col in block.x..(block.x + block.width) {
                result.pixels[row * image.width + col] = block.color;
            }
        }
    }
    result
}

fn run() -> Result<(), String> {
    let args: Vec<String> = env::args().collect();
    if args.len() != 5 {
        return Err("Запуск: cargo run --release -- <input.ppm> <output.ppm> <block_size> <threads>".into());
    }
    let input = Path::new(&args[1]);
    let output = Path::new(&args[2]);
    if input == output {
        return Err("Входной и выходной файлы должны различаться".into());
    }
    let block_size: usize = args[3].parse().map_err(|_| "Размер блока должен быть целым числом")?;
    let thread_count: usize = args[4].parse().map_err(|_| "Число потоков должно быть целым числом")?;
    if block_size == 0 || thread_count == 0 {
        return Err("Размер блока и количество потоков должны быть больше нуля".into());
    }

    let image = read_ppm(input)?;
    let started = Instant::now();
    let sequential = apply_blocks(&image, &sequential_blocks(&image, block_size));
    let sequential_time = started.elapsed();
    let started = Instant::now();
    let parallel = apply_blocks(&image, &parallel_blocks(&image, block_size, thread_count));
    let parallel_time = started.elapsed();
    let equal = parallel == sequential;
    if !equal {
        return Err("Ошибка: параллельный результат не совпадает с последовательным".into());
    }
    write_ppm(output, &parallel)?;
    let (columns, rows) = block_count(&image, block_size);
    println!("Вход: {} ({} x {})", input.display(), image.width, image.height);
    println!("Размер блока: {} x {}", block_size, block_size);
    println!("Блоков: {} ({} столбцов x {} строк)", columns * rows, columns, rows);
    println!("Запрошено потоков: {}", thread_count);
    println!("Последовательная версия: {} мкс", sequential_time.as_micros());
    println!("Параллельная версия:    {} мкс", parallel_time.as_micros());
    println!("Результаты совпадают: {}", if equal { "ДА" } else { "НЕТ" });
    println!("Файл сохранён: {}", output.display());
    Ok(())
}

fn main() {
    if let Err(error) = run() {
        eprintln!("Ошибка: {error}");
        std::process::exit(1);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sample() -> Image {
        Image {
            width: 3,
            height: 2,
            pixels: vec![
                Pixel { r: 0, g: 0, b: 0 },
                Pixel { r: 100, g: 0, b: 0 },
                Pixel { r: 20, g: 20, b: 20 },
                Pixel { r: 0, g: 100, b: 0 },
                Pixel { r: 100, g: 100, b: 0 },
                Pixel { r: 80, g: 80, b: 80 },
            ],
        }
    }

    #[test]
    fn average_color_for_two_by_two_block() {
        let image = sample();
        let blocks = sequential_blocks(&image, 2);
        assert_eq!(blocks.len(), 2);
        assert_eq!(blocks[0].color, Pixel { r: 50, g: 50, b: 0 });
    }

    #[test]
    fn partial_edge_block_is_processed() {
        let image = sample();
        let blocks = sequential_blocks(&image, 2);
        assert_eq!(blocks[1].width, 1);
        assert_eq!(blocks[1].height, 2);
        assert_eq!(blocks[1].color, Pixel { r: 50, g: 50, b: 50 });
    }

    #[test]
    fn parallel_equals_sequential_with_different_threads() {
        let image = sample();
        let expected = apply_blocks(&image, &sequential_blocks(&image, 2));
        for workers in [1, 2, 4] {
            let result = apply_blocks(&image, &parallel_blocks(&image, 2, workers));
            assert_eq!(result, expected);
        }
    }

    #[test]
    fn block_larger_than_image_is_handled() {
        let image = sample();
        let blocks = parallel_blocks(&image, 20, 5);
        assert_eq!(blocks.len(), 1);
        assert_eq!(blocks[0].width, 3);
        assert_eq!(blocks[0].height, 2);
    }
}
