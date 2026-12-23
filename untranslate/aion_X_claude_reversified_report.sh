#!/usr/local/bin/php
<?php
/*** List every chapter that differs between two builds of the Standard Edition ***
 *
 * php reversified_report.php  BEFORE_FOLDER  AFTER_FOLDER  OUTPUT_FILE
 *
 * BEFORE_FOLDER = the *---Standard-Edition.noia files built without the new versification code and tables
 * AFTER_FOLDER  = the same files built with them
 * OUTPUT_FILE   = tab separated: BIBLE, BOOK, CHAPTER
 *
 * A chapter is listed if any verse was added, removed, moved, joined, or changed.
 * If verses moved from one chapter to another, both chapters are listed.
 * Only reads the two folders. Only writes OUTPUT_FILE.
 */
if ($argc!=4) { exit("Usage: php reversified_report.php BEFORE_FOLDER AFTER_FOLDER OUTPUT_FILE\n"); }
list(, $before, $after, $output) = $argv;
if (!is_dir($before)) { exit("ERROR! Not a folder: $before\n"); }
if (!is_dir($after)) { exit("ERROR! Not a folder: $after\n"); }
define('TAIL', '---Standard-Edition.noia');

/* one Bible as [INDEX BOOK CHAPTER][VERSE] = TEXT */
function read_bible($file) {
	if (!($handle=fopen($file,'r'))) { exit("ERROR! Cannot read: $file\n"); }
	$bible = array();
	while (($line=fgets($handle))!==FALSE) {
		$part = explode("\t", rtrim($line,"\r\n"), 5);
		if (count($part)<5 || !ctype_digit($part[0]) || !ctype_digit($part[2]) || !ctype_digit($part[3])) { continue; } // comments and header
		$bible["$part[0]\t$part[1]\t$part[2]"][$part[3]] = trim($part[4]);
	}
	fclose($handle);
	if (empty($bible)) { echo "WARNING! No verses found: $file\n"; }
	return $bible;
}
function names($folder) {
	$names = array();
	foreach(scandir($folder) as $file) { if (substr($file,-strlen(TAIL))==TAIL) { $names[] = substr($file,0,-strlen(TAIL)); } }
	return $names;
}

$old = names($before);
$new = names($after);
foreach(array_diff($old,$new) as $bible) { echo "WARNING! Only in BEFORE, not compared: $bible\n"; }
foreach(array_diff($new,$old) as $bible) { echo "WARNING! Only in AFTER, not compared: $bible\n"; }
$both = array_intersect($old,$new);
if (empty($both)) { exit("ERROR! No Standard-Edition.noia files in common\n"); }
if (!($handle=fopen($output,'w'))) { exit("ERROR! Cannot write: $output\n"); }
fwrite($handle, "BIBLE\tBOOK\tCHAPTER\r\n");
$chapters = $bibles = 0;
foreach($both as $bible) {
	$a = read_bible($before.'/'.$bible.TAIL);
	$b = read_bible($after.'/'.$bible.TAIL);
	$keys = array_unique(array_merge(array_keys($a),array_keys($b)));
	sort($keys, SORT_STRING); // book number, then chapter
	$count = 0;
	foreach($keys as $key) {
		$x = isset($a[$key]) ? $a[$key] : array();	ksort($x);
		$y = isset($b[$key]) ? $b[$key] : array();	ksort($y);
		if ($x===$y) { continue; }
		list(, $book, $chapter) = explode("\t", $key);
		fwrite($handle, "$bible\t$book\t$chapter\r\n");
		++$count;
	}
	$chapters += $count;
	if ($count) { ++$bibles; }
}
fclose($handle);
echo "Compared ".count($both)." Bibles. $chapters chapters differ in $bibles Bibles. Written to $output\n";
