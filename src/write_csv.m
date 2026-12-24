function write_csv(file, header, data)
%WRITE_CSV  Write a matrix with a header line, seven significant digits.

fid = fopen(file, 'w');
fprintf(fid, '%s\n', header);
fprintf(fid, [repmat('%.7g,', 1, size(data, 2) - 1), '%.7g\n'], data');
fclose(fid);
end
