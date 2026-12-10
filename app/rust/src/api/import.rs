//! Bridge API: chart import (engine_rs::import). `.jhd` birth files and CSV -> chart records for the import preview.
//! Not `sync`: a large CSV resolves every row against the atlas, so it runs off the UI thread.
use super::atlas::ATLAS;
use engine_rs::import as i;

/// One chart to preview: `record_json` is `ChartRecord.fromJson` JSON without `id`/`profile_id` (None on error).
pub struct ImportItem {
    /// CSV line the record starts on (header = 1); 0 for a `.jhd` file.
    pub row: i64,
    pub name: String,
    pub record_json: Option<String>,
    pub warnings: Vec<String>,
    pub error: Option<String>,
}

pub struct CsvResult {
    pub rows: Vec<ImportItem>,
    /// File-level notes (ignored columns, no header found).
    pub warnings: Vec<String>,
}

fn item(row: usize, c: i::ImportedChart) -> ImportItem {
    ImportItem {
        row: row as i64,
        record_json: Some(c.record_json().to_string()),
        name: c.name,
        warnings: c.warnings,
        error: None,
    }
}

/// One `.jhd` file (named after the file). Err: the file cannot be read as a `.jhd` birth file.
pub fn import_jhd(bytes: Vec<u8>, file_name: String) -> Result<ImportItem, String> {
    let g = ATLAS.lock().map_err(|e| e.to_string())?;
    i::import_jhd(&bytes, &file_name, g.as_ref()).map(|c| item(0, c))
}

/// A CSV file. Err only for a whole-file problem; a bad row is that row's `error`.
pub fn import_csv(bytes: Vec<u8>) -> Result<CsvResult, String> {
    let g = ATLAS.lock().map_err(|e| e.to_string())?;
    let r = i::import_csv(&bytes, g.as_ref())?;
    Ok(CsvResult {
        rows: r
            .rows
            .into_iter()
            .map(|row| match (row.chart, row.error) {
                (Some(c), _) => item(row.row, c),
                (None, e) => ImportItem {
                    row: row.row as i64,
                    name: String::new(),
                    record_json: None,
                    warnings: vec![],
                    error: Some(e.unwrap_or_default()),
                },
            })
            .collect(),
        warnings: r.warnings,
    })
}
